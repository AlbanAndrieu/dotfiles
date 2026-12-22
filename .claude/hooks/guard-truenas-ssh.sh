#!/usr/bin/env bash
# Hook PreToolUse (Bash) : protège la connexion maître SSH vers TrueNAS, partagée par toutes les sessions.
#
# Un seul chemin mène à TrueNAS : SSH sur 172.17.0.24:9922 (alias truenas, nabla, freenas). La clé est sur
# la YubiKey : ouvrir une connexion demande PIN + touche. Le propriétaire l'ouvre une fois avec `ssht`
# (~/bin/ssht-hold --open) ; toutes les commandes `ssh truenas` passent ensuite par son socket
# ~/.ssh/cm-albandrieu@172.17.0.24:9922 sans clé. Si ce processus meurt, aucune session ne peut la rouvrir
# à distance (22/12/2026 : maître perdu vers 21 h, déploiement NOT_RUN ; les sessions faisaient des
# `pkill -f ssh...` trop larges).
#
# Bloqué :
#   1. fermer ou remplacer la connexion maître : `ssh -O exit|stop|cancel`, `-M`, `ControlMaster=yes|ask|autoask`,
#      `-S`/`ControlPath=` vers TrueNAS ;
#   2. tuer des processus ssh : `pkill`/`killall`/`pgrep … | kill` dont le motif contient « ssh »
#      (sauf `ssh-askpass` seul, la fenêtre du PIN) ;
#   3. supprimer un socket de contrôle ~/.ssh/cm-* ;
#   4. sans connexion maître ouverte, `ssh`/`scp`/`sftp`/`rsync` vers TrueNAS sans `BatchMode=yes` : la commande
#      attendrait le PIN en silence. Avec `BatchMode=yes` elle échoue tout de suite : autorisée. Le refus
#      affiche le diagnostic de `ssht-hold --status` (socket mort, connexion orpheline) ;
#   5. `ssht-hold` sauf `--status` : ouvrir demande la YubiKey, `--cancel` ferme pour toutes les sessions.
# shellcheck disable=SC2016 # les accents graves des messages sont du Markdown
set -uo pipefail

command=$(jq -r '.tool_input.command // empty' 2>/dev/null)
[[ -n "${command}" ]] || exit 0

deny() {
  printf '🔒 BLOQUÉ (guard-truenas-ssh) : %s\n\n' "$1" >&2
  [[ -n "${2-}" ]] && printf '%s\n\n' "$2" >&2
  cat >&2 <<'EOF'
La connexion maître SSH vers TrueNAS est partagée par toutes les sessions et seul le propriétaire peut la
rouvrir (YubiKey, `ssht`). Pour TrueNAS : `ssh -O check truenas`, puis `ssh -o BatchMode=yes truenas '…'`.
Diagnostic en lecture seule : `~/bin/ssht-hold --status`.
Sans connexion maître, marque l'étape NOT_RUN et demande au propriétaire de lancer `ssht` ; ne la ferme,
ne la remplace et ne la tue jamais.
EOF
  exit 2
}

# Le corps d'un heredoc lu par un autre programme qu'un shell ou ssh (python3, cat, git commit -F -)
# est du texte : une doc qui cite `pkill -f ssh` n'est pas une commande (22/12 : faux positif).
command=$(awk -v q="'" '
  skip { line = $0; if (dash) sub(/^\t+/, "", line); if (line == delim) skip = 0; next }
  { print }
  match($0, "<<-?[[:space:]]*[\"" q "]?[A-Za-z_][A-Za-z0-9_]*") {
    # Lecteur du heredoc : la commande qui porte `<<` (après le dernier ; & |) ou un `| bash` qui suit.
    before = substr($0, 1, RSTART - 1); sub(/.*[;&|]/, "", before); after = substr($0, RSTART + RLENGTH)
    delim = substr($0, RSTART, RLENGTH); dash = (delim ~ /^<<-/)
    gsub("^<<-?[[:space:]]*[\"" q "]?", "", delim)
    shell = "(^|[^A-Za-z0-9_-])(bash|sh|zsh|ssh)([[:space:]]|$)"
    if (before !~ shell && after !~ "[|].*" shell) skip = 1
  }' <<<"${command}")
# Un texte entre guillemets (message de commit, commande distante) n'est pas une commande locale.
unquoted=$(sed -E "s/\"[^\"]*\"//g; s/'[^']*'//g" <<<"${command}")
host='(truenas|nabla|freenas|172\.17\.0\.24)([^A-Za-z0-9_.-]|$)'
client='(^|[^A-Za-z0-9_./-])(ssh|scp|sftp|rsync)[[:space:]]'

# 2. Tuer des processus ssh. La commande doit être hors guillemets (pas un message de commit) ; le motif,
# souvent entre guillemets, se lit sur le texte brut. `pgrep` seul (lecture) reste permis.
raw=${command//ssh-askpass/}
if grep -Eq '(^|[^A-Za-z0-9_-])(pkill|killall)([[:space:]]|$)' <<<"${unquoted}" \
  && grep -Eq '(^|[^A-Za-z0-9_-])(pkill|killall)[[:space:]][^;&|]*ssh' <<<"${raw}"; then
  deny "tuer des processus ssh coupe la connexion maître de toutes les sessions"
fi
if grep -Eq '(^|[^A-Za-z0-9_-])kill([[:space:]]|$)' <<<"${unquoted}" \
  && grep -Eq '(^|[^A-Za-z0-9_-])pgrep[[:space:]][^;&|)]*ssh' <<<"${raw}"; then
  deny "tuer des processus ssh coupe la connexion maître de toutes les sessions"
fi

# 3. Supprimer un socket de contrôle.
grep -Eq '(^|[^A-Za-z0-9_-])(rm|unlink)[[:space:]][^;&|]*(\.ssh/cm-|/cm-[^[:space:]]*@)' <<<"${command}" \
  && deny "supprimer un socket ~/.ssh/cm-* coupe l'accès de toutes les sessions"

# 5. ssht-hold lancé (pas lu ni cité) : seul --status est permis.
call='(^|[;&|(]|\$\()[[:space:]]*((bash|sh|exec|sudo|env)[[:space:]]+)?([^[:space:];&|]*/)?ssht-hold'
while read -r run; do
  [[ -z "${run}" || "${run}" =~ [[:space:]]--status$ ]] \
    || deny "ssht-hold ouvre (YubiKey) ou ferme (--cancel) la connexion maître : réservé au propriétaire"
done < <(grep -Eo "${call}([[:space:]]+[^[:space:];&|)]+)?" <<<"${unquoted}")

# Les règles suivantes ne visent que les commandes vers TrueNAS.
grep -Eq "${client}[^;&|]*${host}" <<<"${unquoted}" || exit 0

# Commande distante (entre guillemets) qui tue sshd ou ssh sur TrueNAS : coupe aussi la connexion maître.
grep -Eq '(pkill|killall)[[:space:]][^;&|]*ssh' <<<"${raw}" \
  && deny "tuer sshd ou ssh sur TrueNAS coupe la connexion maître de toutes les sessions"

# 1. Fermer ou remplacer la connexion maître.
grep -Eq -- '-O[[:space:]]*(exit|stop|cancel)' <<<"${unquoted}" \
  && deny "fermer la connexion maître (\`ssh -O exit|stop\`) est réservé au propriétaire"
# Drapeaux sensibles à la casse (-M, -S) ; noms d'options ssh insensibles à la casse.
{ grep -Eq -- '(^|[[:space:]])-[A-Za-z]*M[A-Za-z]*([[:space:]]|$)|(^|[[:space:]])-S[[:space:]]' <<<"${unquoted}" \
  || grep -Eiq -- 'ControlMaster[[:space:]=]+(yes|ask|autoask)|ControlPath[[:space:]=]' <<<"${unquoted}"; } \
  && deny "une seconde connexion maître ne se partage pas ou prend la place du socket partagé"

# 4. Sans connexion maître, ne jamais attendre le PIN en silence.
grep -Eq -- '-O[[:space:]]*check' <<<"${unquoted}" && exit 0
grep -q 'BatchMode=yes' <<<"${command}" && exit 0
ssh -o BatchMode=yes -O check "${TRUENAS_SSH_CONTROL_HOST:-truenas}" >/dev/null 2>&1 && exit 0
diagnosis=$(timeout 5 "${HOME}/bin/ssht-hold" --status "${TRUENAS_SSH_CONTROL_HOST:-truenas}" 2>/dev/null)
deny "aucune connexion maître vers TrueNAS : cette commande attendrait le PIN de la YubiKey en silence" "${diagnosis}"
