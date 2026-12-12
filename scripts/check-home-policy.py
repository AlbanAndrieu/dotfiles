#!/usr/bin/env python3
"""Read-only, output-redacted preflight of the staged Git index.

Not a credential scanner: use Gitleaks, SOPS and systemd-analyze.
Only Git-index blobs are parsed; do not read live HOME files or run scripts.
"""

from __future__ import annotations

import argparse
import configparser
import json
from pathlib import Path
import re
import shlex
import subprocess
import sys
import tomllib

LEGACY_REVIEW = frozenset(
    {
        ".env.local",
        ".config/pypoetry/auth.toml",
        ".docker/config.json",
    },
)
PROHIBITED_EXACT = frozenset(
    {
        ".env",
        ".kube/config",
        ".config/gh/hosts.yml",
        ".aws/credentials",
        ".config/sops/age/keys.txt",
        ".terraform.d/credentials.tfrc.json",
        ".vault-token",
    },
)
SECRET_FIELD = re.compile(r"(?:TOKEN|SECRET|PASSWORD|PASSWD|API_?KEY|PRIVATE_KEY|CREDENTIAL)", re.I)
NPM_AUTH = re.compile(r"^\s*[^#\s]*?(?:_authToken|_password|_auth)\s*=\s*(.*?)\s*$", re.I)
SOPS_PLAINTEXT = re.compile(r"^\s*(?:client-key-data|token|password):\s*(?!ENC\[|\{|$)\S+", re.M)


def issue(level: str, code: str, path: str) -> dict[str, str]:
    return {"level": level, "code": code, "path": path}


def tracked(root: Path) -> list[str]:
    result = subprocess.run(
        ["git", "-C", str(root), "ls-files", "--cached", "-z", "--full-name"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        check=True,
        timeout=15,
    )
    return sorted(p.decode("utf-8", errors="replace") for p in result.stdout.split(b"\0") if p)


def prohibited_path(path: str) -> bool:
    name = Path(path).name
    return (
        path in PROHIBITED_EXACT
        or name == ".env"
        or path.startswith((".aws/", ".azure/", ".terraform.d/", ".gnupg/private-keys-v1.d/"))
        or path.startswith(".ssh/id_")
        or name.endswith((".tfstate", ".tfstate.backup", ".p12", ".pfx", ".key"))
        or (name.startswith(".env.") and path not in LEGACY_REVIEW and name not in {".env.example", ".env.sample", ".env.template"})
    )


def audit_unit(content: str, rel: str) -> tuple[dict, list[dict]]:
    notes: list[dict] = []
    unit: dict = {
        "name": Path(rel).name,
        "after": [],
        "wants": [],
        "requires": [],
        "part_of": [],
        "wanted_by": [],
        "has_exec_start": False,
        "uses_environment_file": False,
    }
    cfg = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        cfg.read_string(content)
        for field, section, option in (
            ("after", "Unit", "After"),
            ("wants", "Unit", "Wants"),
            ("requires", "Unit", "Requires"),
            ("part_of", "Unit", "PartOf"),
            ("wanted_by", "Install", "WantedBy"),
        ):
            # systemd accumulates repeated dependencies; an empty line resets.
            values: list[str] = []
            for match in re.finditer(r"^\s*" + re.escape(option) + r"\s*=(.*)$", content, re.M):
                values = values + match.group(1).split() if match.group(1).strip() else []
            unit[field] = sorted(set(values))
        unit["has_exec_start"] = cfg.has_option("Service", "ExecStart")
        unit["uses_environment_file"] = cfg.has_option("Service", "EnvironmentFile")
        if not unit["has_exec_start"]:
            notes.append(issue("block", "UNIT_NO_EXECSTART", rel))
        # systemd adds multiple Environment= directives. A generic INI parser
        # keeps only the last one and could miss credentials in earlier lines.
        for raw in content.splitlines():
            if not re.match(r"^\s*Environment\s*=", raw):
                continue
            for variable in shlex.split(raw.partition("=")[2]):
                key, sep, value = variable.partition("=")
                if sep and SECRET_FIELD.search(key) and value:
                    notes.append(issue("block", "INLINE_UNIT_SECRET_FIELD", rel))
                    break
    except (OSError, UnicodeError, ValueError, configparser.Error):
        notes.append(issue("block", "UNIT_PARSE_ERROR", rel))
    return unit, notes


def indexed_text(root: Path, rel: str) -> str:
    # Explicit stage-0 Git object, never the active file in $HOME.
    result = subprocess.run(
        ["git", "-C", str(root), "show", ":" + rel],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        check=True,
        timeout=15,
    )
    if len(result.stdout) > 1024 * 1024:
        raise ValueError("staged blob too large")
    return result.stdout.decode("utf-8")


def audit(root: Path) -> dict:
    root = root.resolve()
    names = tracked(root)
    notes: list[dict] = []
    units: list[dict] = []
    for rel in names:
        if rel in LEGACY_REVIEW:
            notes.append(issue("review", "LEGACY_TRACKED_CONFIGURATION", rel))
        elif prohibited_path(rel):
            notes.append(issue("block", "TRACKED_PRIVATE_PATH", rel))
        # Only known config blobs are read; nothing is opened in the live HOME.
        if not (
            rel
            in {
                ".env.local",
                ".docker/config.json",
                ".config/pypoetry/auth.toml",
                ".npmrc",
                ".kube/config.sops.yaml",
            }
            or (rel.startswith(".config/systemd/user/") and rel.endswith(".service"))
        ):
            continue
        try:
            content = indexed_text(root, rel)
        except (OSError, UnicodeError, ValueError, subprocess.SubprocessError):
            notes.append(issue("block", "INDEX_BLOB_UNREADABLE", rel))
            continue
        if rel == ".env.local":
            for line in content.splitlines():
                if not line.strip() or line.lstrip().startswith("#"):
                    continue
                key, sep, value = line.partition("=")
                if sep and SECRET_FIELD.search(key) and value.strip() and not re.search(r"\$[A-Za-z_{]|ENC\[", value):
                    notes.append(issue("block", "ENV_LOCAL_INLINE_SECRET", rel))
                    break
        elif rel == ".docker/config.json":
            try:
                obj = json.loads(content)
                for entry in (obj.get("auths") or {}).values():
                    if not isinstance(entry, dict) or any(entry.get(k) for k in ("auth", "identitytoken", "password", "registrytoken")):
                        notes.append(issue("block", "DOCKER_EMBEDDED_AUTH", rel))
                        break
            except (OSError, ValueError, AttributeError, TypeError):
                notes.append(issue("block", "DOCKER_CONFIG_INVALID", rel))
        elif rel == ".config/pypoetry/auth.toml":
            try:
                obj = tomllib.loads(content)
                if any(isinstance(v, dict) and any(k in v for k in ("password", "token", "api-key")) for group in obj.values() if isinstance(group, dict) for v in group.values()):
                    notes.append(issue("block", "POETRY_INLINE_CREDENTIAL", rel))
            except (OSError, ValueError):
                notes.append(issue("block", "POETRY_CONFIG_INVALID", rel))
        elif rel == ".npmrc":
            try:
                for line in content.splitlines():
                    match = NPM_AUTH.match(line)
                    if match and match.group(1) and not re.fullmatch(r"\$\{[A-Za-z_][A-Za-z_0-9]*\}", match.group(1)):
                        notes.append(issue("block", "NPM_LITERAL_AUTH", rel))
                        break
            except (OSError, UnicodeError):
                notes.append(issue("block", "NPMRC_READ_ERROR", rel))
        elif rel == ".kube/config.sops.yaml":
            try:
                if "sops:" not in content or "ENC[" not in content or SOPS_PLAINTEXT.search(content):
                    notes.append(issue("block", "KUBECONFIG_NOT_ENCRYPTED", rel))
            except (OSError, UnicodeError):
                notes.append(issue("block", "KUBECONFIG_READ_ERROR", rel))
        elif rel.startswith(".config/systemd/user/") and rel.endswith(".service"):
            unit, findings = audit_unit(content, rel)
            units.append(unit)
            notes.extend(findings)
    return {
        "status": "BLOCKED" if any(n["level"] == "block" for n in notes) else "REVIEW" if notes else "PASS",
        "source": "git-staged-index-only",
        "offline": True,
        "mutations": False,
        "tracked_count": len(names),
        "findings": notes,
        "user_units": units,
        "limitations": "Only selected staged Git blobs parsed; no live HOME files opened or values output. Gitleaks/SOPS/systemd-analyze remain required.",
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--format", choices=("text", "json"), default="text")
    args = parser.parse_args(argv)
    try:
        result = audit(args.root)
    except (OSError, subprocess.SubprocessError):
        print("BLOCKED: Git index unavailable; no HOME state modified", file=sys.stderr)
        return 2
    if args.format == "json":
        print(json.dumps(result, indent=2, sort_keys=True))
    else:
        print(f"{result['status']}: {result['tracked_count']} tracked paths; {len(result['user_units'])} user units; {len(result['findings'])} findings")
        for note in result["findings"]:
            print(f"{note['level'].upper()} {note['code']}: {note['path']}")
        for unit in result["user_units"]:
            print(f"UNIT {unit['name']}: after={','.join(unit['after']) or '-'} wants={','.join(unit['wants']) or '-'}")
    return 2 if result["status"] == "BLOCKED" else 0


if __name__ == "__main__":
    raise SystemExit(main())
