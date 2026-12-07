#!/usr/bin/env python3
"""Run the canonical read-only public SSH key inventory.

No automatic clone or install; no second inventory implementation.
"""

import os
from pathlib import Path
import sys

COLLECTOR = "scripts/audit-ssh-crypto.py"


def checkout():
    default = Path.home() / "w/ansible-workstation"
    return Path(os.environ.get("ANSIBLE_WORKSTATION_DIR") or default)


def main(argv):
    script = checkout() / COLLECTOR
    if not script.is_file():
        print(
            "SSH inventory collector missing; use a reviewed ansible-workstation checkout",
            file=sys.stderr,
        )
        return 2
    os.execv(sys.executable, [sys.executable, "-B", str(script), *argv])


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
