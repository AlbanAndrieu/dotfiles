#!/usr/bin/env bash
# This repo can be checked out directly into HOME. The historical rsync-based
# bootstrap would copy tracked and untracked files over that live HOME.
# Retire that mutating path: only a read-only offline preflight is supported.
if [[ "${BASH_SOURCE[0]}" != "$0" ]]; then
  printf 'BLOCKED: do not source bootstrap.sh; it no longer modifies HOME.\n' >&2
  return 2
fi
set -Eeuo pipefail
if [[ $# -gt 1 || ( $# -eq 1 && "${1}" != "--check" ) ]]; then
  printf 'BLOCKED: bootstrap.sh supports only --check (default); no --force/--apply.\n' >&2
  exit 2
fi
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
exec python3 -B "$root/scripts/check-home-policy.py" --root "$root"
