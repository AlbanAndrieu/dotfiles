#!/usr/bin/env bash
# PreToolUse hook (Bash) — never let a command wait silently on the owner's YubiKey.
#
# GitHub pushes go over SSH (url.git@github.com:.pushInsteadOf) with an ED25519-SK key: without an
# open SSH master connection, ssh-askpass asks for the PIN and a touch, and the agent's command
# hangs unseen (05/12/2026: a `git push` waited 40 min). Fetch, pull and clone use HTTPS
# (url.https://github.com/.insteadOf) and never need the key.
#
# Blocked, when no master connection to github.com is open: `git push`, and `ssh` to github.com.
# Allowed: commands with `BatchMode=yes` (they fail fast instead of prompting) and `git-agent-push`,
# which falls back to HTTPS with the gh token instead of prompting (owner decision 17/12/2026).
# shellcheck disable=SC2016 # backticks in the deny message are Markdown, not command substitution
set -uo pipefail

command=$(jq -r '.tool_input.command // empty' 2>/dev/null)
[[ -n "${command}" ]] || exit 0

# Quoted text (a commit message) is dropped first: a word there is not a command.
unquoted=$(sed -E "s/\"[^\"]*\"//g; s/'[^']*'//g" <<<"${command}")
grep -Eq -- '(^|[^A-Za-z0-9_-])git([[:space:]]+-[Cc][[:space:]]+[^[:space:];&|]+)*[[:space:]]+push([[:space:]]|$)|(^|[^A-Za-z0-9_-])ssh[[:space:]][^;&|]*github\.com' <<<"${unquoted}" || exit 0
grep -q 'BatchMode=yes' <<<"${command}" && exit 0
ssh -o BatchMode=yes -O check "${GITHUB_SSH_CONTROL_HOST:-git@github.com}" >/dev/null 2>&1 && exit 0

cat >&2 <<'EOF'
🔑 BLOCKED: plain `git push` would wait on the owner's YubiKey (PIN + touch).

No SSH master connection to github.com is open. Do not ask the owner to push (owner decision
17/12/2026): run the same arguments with `git-agent-push` (~/bin), e.g.
  git-agent-push -u origin <branch>      git-agent-push --force-with-lease=<branch>:<sha> origin <branch>
It reuses SSH when a master connection is open, otherwise pushes over HTTPS with the `gh`
keyring token and never prompts. All gates (L2/L3, pre-push) still apply before pushing.
EOF
exit 2
