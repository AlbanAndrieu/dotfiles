#!/usr/bin/env bash
# Hook PreToolUse (mcp__terminal__run_in_terminal) : ne jamais pousser par le terminal du propriétaire.
#
# Chaque commande tapée dans son terminal affiche une carte d'approbation, même en mode
# contournement, et un `git push` SSH y attend la YubiKey. Depuis le 17/12/2026, l'agent pousse
# lui-même avec `git-agent-push` (~/bin) dans Bash : SSH si une connexion maître est ouverte,
# sinon HTTPS avec le jeton `gh`, sans invite. Ce hook refuse donc `git push`, `git-agent-push`
# et `ssh … github.com` envoyés au terminal.
# shellcheck disable=SC2016 # les backticks du message sont du Markdown
set -uo pipefail

command=$(jq -r '.tool_input.command // empty' 2>/dev/null)
[[ -n "${command}" ]] || exit 0

# Le texte entre guillemets (message de commit) est retiré : un mot là n'est pas une commande.
unquoted=$(sed -E "s/\"[^\"]*\"//g; s/'[^']*'//g" <<<"${command}")
grep -Eq -- '(^|[^A-Za-z0-9_-])git([[:space:]]+-[Cc][[:space:]]+[^[:space:];&|]+)*[[:space:]]+push([[:space:]]|$)|(^|[^A-Za-z0-9_-])git-agent-push([[:space:]]|$)|(^|[^A-Za-z0-9_-])ssh[[:space:]][^;&|]*github\.com' <<<"${unquoted}" || exit 0

cat >&2 <<'EOF'
🔑 BLOQUÉ : ne pas pousser par le terminal du propriétaire (carte d'approbation, YubiKey).

Lancer la poussée dans Bash avec `git-agent-push` et les mêmes arguments que `git push`, ex.
  git -C <clone> ... ; cd <clone> && git-agent-push -u origin <branche>
SSH si une connexion maître est ouverte, sinon HTTPS avec le jeton `gh`, sans invite.
EOF
exit 2
