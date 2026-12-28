#!/usr/bin/env bash
# Tests de non-régression de guard-truenas-ssh.sh : bash ~/.claude/hooks/test-guard-truenas-ssh.sh
# Chaque cas passe un appel Bash au hook et vérifie qu'il est bloqué (2) ou permis (0).
# shellcheck disable=SC2016,SC2088 # les cas sont des commandes littérales : ni $VARS ni ~ ne doivent s'étendre
set -uo pipefail

hook=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/guard-truenas-ssh.sh
failures=0

check() {
  local expected=$1 command=$2 actual
  jq -n --arg command "${command}" '{tool_input: {command: $command}}' | "${hook}" >/dev/null 2>&1
  actual=$?
  if [[ "${actual}" != "${expected}" ]]; then
    echo "FAIL : attendu ${expected}, obtenu ${actual} — ${command}"
    failures=$((failures + 1))
  fi
}

# Hôte de contrôle sans connexion maître : la règle 4 s'applique.
TRUENAS_SSH_CONTROL_HOST=truenas-guard-test.invalid
export TRUENAS_SSH_CONTROL_HOST

# 1. Fermer ou remplacer la connexion maître.
check 2 'ssh -O exit truenas'
check 2 'ssh -o BatchMode=yes -O stop truenas'
check 2 'ssh -fN -o ControlMaster=yes -o ControlPersist=4h truenas'
check 2 'ssh -fNM truenas'
check 2 'ssh -o controlmaster=autoask -p 9922 albandrieu@172.17.0.24 true'
check 2 'ssh -o BatchMode=yes -S /tmp/sock truenas true'
check 2 'ssh -o BatchMode=yes -o ControlPath=none nabla true'
# 2. Tuer des processus ssh (22/12 : maître perdu pour toutes les sessions).
check 2 'pkill -f ssh'
check 2 "pkill -f 'ssh -fN'"
check 2 'killall ssh'
check 2 'pgrep -f "ssh.*truenas" | xargs kill'
check 2 'kill $(pgrep -f ssh)'
check 2 'ssh -o BatchMode=yes truenas "sudo pkill -f sshd"'
check 0 'pkill -f ssh-askpass'
check 0 'pgrep -af ssh'
check 0 'git commit -m "fix: ne plus faire pkill ssh"'
check 0 'pkill -f vite'
# Heredoc : texte pour python3/cat (permis), commandes pour un shell ou ssh (contrôlées).
# Seul le lecteur du heredoc compte, pas un `bash` plus tôt sur la ligne (22/12 : faux positif).
check 0 $'bash t.sh && cat > m.txt <<\'EOF\'\n  ssht-hold --status ; ssht-hold lancé\nkillall ssh\nEOF'
check 2 $'cat <<\'EOF\' | bash\npkill -f ssh\nEOF'
check 0 $'python3 - <<\'EOF\'\nnote = """never pkill -f ssh, never ssh -O exit truenas"""\nEOF\necho fini'
check 0 $'cat > notes.md <<EOF\nkillall ssh\nrm ~/.ssh/cm-x@h:22\nEOF'
check 2 $'cat > notes.md <<EOF\ntexte\nEOF\npkill -f ssh'
check 2 $'bash <<\'EOF\'\npkill -f ssh\nEOF'
check 2 $'ssh -o BatchMode=yes truenas <<-EOF\n\tsudo pkill sshd\n\tEOF'
# 3. Supprimer un socket de contrôle.
check 2 'rm -f ~/.ssh/cm-albandrieu@172.17.0.24:9922'
check 2 'rm ~/.ssh/cm-*'
check 0 'rm -f ~/w/nabla-ops/tmp/cm-notes.txt'
# 4. Sans connexion maître : BatchMode échoue vite (permis), sinon le PIN attendrait en silence.
check 2 'ssh truenas hostname'
check 2 'ssh -p 9922 albandrieu@172.17.0.24 uptime'
check 2 'scp truenas:/tmp/x .'
check 2 'rsync -av truenas:/mnt/cpool/x ./x'
check 0 'ssh -o BatchMode=yes -o ConnectTimeout=8 truenas "hostname; sudo -n true"'
check 0 'ssh -O check truenas'
check 0 'ssh -o BatchMode=yes github.com'
check 0 'just truenas-apply-heartbeat'
check 0 'ssh-keygen -lf ~/.ssh/known_hosts'
check 0 'echo truenas'
# 5. ssht-hold : lancé, seul --status passe ; lu ou cité, il reste permis.
check 2 'ssht-hold --open'
check 2 '~/bin/ssht-hold --cancel'
check 2 'ssht-hold "2027-01-05 18:00"'
check 2 'ssht-hold --status; bash ~/bin/ssht-hold --cancel truenas'
check 0 '~/bin/ssht-hold --status'
check 0 'ssht-hold --status truenas | head'
check 0 'shellcheck ~/bin/ssht-hold && python3 ~/bin/test-ssht-hold'
check 0 'git add bin/ssht-hold bin/test-ssht-hold'

# Le refus « aucune connexion maître » affiche le diagnostic de ssht-hold --status.
message=$(jq -n '{tool_input: {command: "ssh truenas hostname"}}' | "${hook}" 2>&1 >/dev/null)
grep -q 'connexion maître : absente' <<<"${message}" || {
  echo "FAIL : diagnostic ssht-hold absent du refus"
  failures=$((failures + 1))
}

# Avec une connexion maître ouverte, la même commande passe (hôte de contrôle factice : `ssh` simulé).
fake=$(mktemp -d -p "${HOME}/w/nabla-ops/tmp" 2>/dev/null || mktemp -d)
trap 'rm -r -f -- "${fake}"' EXIT
printf '#!/bin/sh\n[ "$3" = "-O" ] && [ "$4" = check ] && exit 0\nexit 255\n' >"${fake}/ssh"
chmod 755 "${fake}/ssh"
PATH="${fake}:${PATH}" check 0 'ssh truenas hostname'
PATH="${fake}:${PATH}" check 2 'ssh -O exit truenas'

if ((failures)); then
  echo "${failures} échec(s)"
  exit 1
fi
echo "guard-truenas-ssh : tous les cas passent"
