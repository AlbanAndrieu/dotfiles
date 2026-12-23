# Roadmap dotfiles — profil workstation Ubuntu

**Périmètre :** uniquement `AlbanAndrieu/dotfiles`. Architecture acceptée : [contrat Option A](workstation-ownership.md). Les opérations système relèvent d'[ansible-workstation](https://github.com/AlbanAndrieu/ansible-workstation/blob/master/docs/roadmap-workstation.md) et les YubiKey de [nabla-compose](https://github.com/AlbanAndrieu/nabla-compose/blob/master/docs/roadmap-workstation-yubikey.md).

| Priorité | Action unique | Critère de fin | État au 12/12/2026 |
| --- | --- | --- | --- |
| P0 | Maintenir `.bashrc`, Starship, Terminator, OpenClaw completions sécurisés | Démarrage interactif sans erreur, 7/7 contrats Bash et 4/4 PTY | Tests déjà observés PASS ; terminal neuf reste à confirmer |
| P0 | Conserver la PR dotfiles #1 fusionnée comme référence, sans régression | `main` contient les réparations Direnv/mise sans état utilisateur perdu | Fusion vérifiée |
| P1 | Extraire l'inventaire système canonique vers Ansible puis transformer l'ancien collecteur en wrapper | Un seul format JSON v1 et un seul collecteur actif ; comparaison des sorties | **FAIT (11/11)** : `bin/inspect-workstation-system.py` lance le collecteur d'`ansible-workstation` ; JSON identique (plus `provenance`) et résumé identique avant la bascule |
| P1 | Inventorier les unités `systemd --user` et leurs dépendances | Unités versionnées sans secret, activation opt-in documentée | **CODED** : précontrôle statique et dépendances depuis l'index Git ; validation réelle `systemd-analyze` NOT_RUN |
| P1 | Décrire un bootstrap utilisateur post-réinstallation, offline-first | Rejeu idempotent sur un `HOME` temporaire, sans écrasement | **CODED** : ancien `git pull` + `rsync` neutralisé, `bootstrap.sh --check` sans écriture ; déploiement / restauration NOT_RUN |
| P2 | Séparer les fichiers sensibles des dotfiles suivis | Tests d'ignore et absence de credentials dans Git | **PARTIEL** : politique index Git + tests négatifs ; trois fichiers historiques suivis restent en REVIEW, retrait différé pour ne pas effacer de fichiers dans le HOME actif |
| P2 | Ajouter des preuves locales de démarrage et de latence du prompt | Sans scan complet de `$HOME`, sans CI payante | À faire : hyperfine sur HOME isolé, runtime NOT_RUN |
| P1 | PT-01 — intégrer pass-triage dans le bootstrap utilisateur et les consignes globales | [moteur principal](https://github.com/AlbanAndrieu/nabla-openclaw/blob/master/scripts/coder/devbox-pass-triage.py) ; [contrat d'extensions et déploiement](https://github.com/AlbanAndrieu/nabla-openclaw/pull/57) ; un seul binaire utilisateur épinglé, profils Claude/Codex et extension uniquement pour contrats spécifiques aux dotfiles si nécessaire. Parité des hooks et tests de refus, recette en clone isolé et HOME temporaire, jamais dans le HOME actif | **PARTIEL — NOT_RUN runtime** : PR #12 fusionnée ; protocole 2 [OpenClaw #57](https://github.com/AlbanAndrieu/nabla-openclaw/pull/57) et protocole 3 [OpenClaw #58](https://github.com/AlbanAndrieu/nabla-openclaw/pull/58) fusionnés ; l'installation utilisateur et la recette plugin restent à réceptionner. [Décision factory SF-04/SF-05](https://github.com/AlbanAndrieu/nabla-openclaw/pull/58) : le bootstrap utilisateur équipe seulement l’opérateur (port-forward localhost via identité Kubernetes autorisée) ; jamais de worker exécuté dans le HOME personnel, aucun Job, trousseau, token ou kubeconfig partagé avec la factory. Aucun nouveau cron. |

**Hors périmètre :** gestion PAM, Secure Boot, règles Docker/nftables, DNS de l'OS, sauvegardes Restic, transactions de cartes YubiKey.

**Règles :** exécution locale des tests ; commits `[skip ci]` ; PR Draft ; aucune fusion automatique ; aucune mutation de secrets.

## CRYPTO-01 / H13
- Baseline client SSH dans `.config/ssh/common.conf` : retirer CBC/3DES/RC4, SHA-1 KEX, RSA-SHA1 et DSA, sans imposer PQC avant compatibilité. Les blocs privés ont priorité ; vérifier `ssh -G` par alias puis connexion réelle sur canari, rollback et accès de secours.
- `bin/inspect-ssh-crypto.py` délègue au collecteur public de [Workstation](https://github.com/AlbanAndrieu/ansible-workstation/pull/57) déjà revu, jamais de téléchargement ou montage de secrets. Empreintes optionnelles privées seulement.
- [Politique H13](https://github.com/AlbanAndrieu/nabla-compose/pull/542) : négociation, clés d'hôte et signatures séparées. Runtime NOT_RUN, aucun changement de HOME actif.

## H13 / SAST-01 — ergonomie utilisateur et scans sources (08/12)

P1 : réutiliser le [contrat commun SARIF / pilote Compose #559](https://github.com/AlbanAndrieu/nabla-compose/pull/559) sur clone personnel isolé de dotfiles, jamais HOME actif ou checkout Job.
Opérateur : outil utilisateur approuvé et épinglé, aucune installation implicite, aucun accès aux secrets ou identités, aucun scan de fichiers ignorés/privés, aucun nouveau cron. Garder les hooks et le moteur pass-triage uniques, proposer uniquement commandes et reçus privés; tester en HOME temporaire avant recette. NOT_RUN.

Cible « Renovate du code source » : [OASIS SARIF 2.1.0 Errata 01](https://docs.oasis-open.org/sarif/sarif/v2.1.0/sarif-v2.1.0.html) et [schéma officiel épinglé](https://github.com/oasis-tcs/sarif-spec/blob/1742a253eb654bf8a4ed7c60eaef7412b2c23553/sarif-2.1/schema/sarif-schema-2.1.0.json) privilégiés pour rapports SAST, baselines et fixes.
P1 : utiliser `validate`/`baseline` Compose sur clones jetables, contrôler les quatre états (`absent` ≠ résolu), préparer les fixes de règle SARIF ou IA locale via la factory.
Vérifier chemins suivis, SHA, tests négatifs sur HOME temporaire et rescan de même profil; aucune application sur le HOME actif, aucun merge automatique. Mesurer l'évolution du backlog dans DefectDojo; runtime NOT_RUN.

## HOME-01 — Précontrôle offline et composants mutualisés (12/12/2026)

- [Procédure de préparation](bootstrap-home-offline.md) ; aucun `apply` ni sauvegarde/restauration dans le HOME actif.
- Contrats locaux Python standard library (index Git, chemins suivis et dépendances systemd), plus tests négatifs isolés ; aucune nouvelle bibliothèque ni scan récursif.
- Gitleaks, SOPS, pre-commit, systemd, Ansible, Chezmoi/Stow et hyperfine retenus selon leur rôle ; pas de moteurs de secrets, système ou dotfiles maison.
- Trois configurations historiquement versionnées demandent une migration sécurisée, et le mode Ubuntu `bypassPermissions` ne remplace pas l'isolation du poste professionnel.
- CODED : code, documentation, hooks de recette ; TESTED local : 15 tests Python isolés ; CI et runtime workstation NOT_RUN avant preuve au SHA exact ; DEPLOYED/ACCEPTED : NOT_RUN.

## AGENT-01 — Coût des sessions d'agent (22/12/2026)

Mesure sur une session longue : 1 268 appels Bash, ~550 k tokens de sorties d'outils, dont 38 sorties de plus de 8 k caractères.

- **CODED / TESTED local** : trois outils dans `bin/`, consigne dans `.claude/CLAUDE.md`, 4 tests dans `bin/test-ops-run`.
  - `ops-run` : journal complet, résumé borné.
  - `agent-index` : index TSV des skills et des scripts de tous les dépôts.
  - `nabla-status` : YubiKey, Vaultwarden, SSH TrueNAS, LAN, DefectDojo et PR ouvertes en un seul appel.
- **Passes planifiées (23/12)** : une passe du site sur une ligne qui n'attendait qu'une réception runtime a coûté 62 k tokens de contexte, pour aucun changement (mesure : `agent-transcript-cost`). Le triage du site saute désormais une ligne inchangée pendant 24 h (nabla-site-alban, PR « passe sans modèle »).
- **À faire par le propriétaire (passes `claude -p` en cron)** : `claude setup-token`, puis `CLAUDE_CODE_OAUTH_TOKEN=…` dans `~/.config/agent-pass/env` (0600). La porte s'arrête sinon sur « OAuth session expired ». Accepter une fois la confiance de chaque clone de passe (`claude` interactif dans le clone), sinon ses `permissions.allow` sont ignorées.
- **À faire par le propriétaire (permissions)** : un agent ne modifie pas ses propres permissions. Ajouter à `permissions.additionalDirectories` de `.claude/settings.json` :
  - `nabla-compose-ops`, `fastapi-sample-ops`, `dotfiles-ops` et `ansible-workstation-ops`, sous `/workspace/users/albandrieu30/` ;
  - `nabla-ops` y est déjà.

  Puis choisir le mode `acceptEdits` ou `auto` dans l'app. Critère de fin : plus aucune demande de validation pour un fichier de travail sous `~/w/*-ops`.
- **À faire** : désactiver les connecteurs MCP inutilisés dans les projets perso (Datadog, Retool, Microsoft 365, Notion, Slack). Leurs listes d'outils sont rechargées à chaque tour.
- **Portabilité (23/12)** : `AGENT_OPS_DIR` vaut `~/w/nabla-ops` par défaut, avec repli sur `~/.cache/agent-ops` hors workstation. `AGENT_WORK_DIR` prend sinon les dépôts Git de premier niveau. Dans `nabla-status`, un outil absent donne `SKIP`, pas une panne. Tests façon devbox (HOME isolé) dans `bin/test-ops-run`. Consigne pour Claude (`.claude/CLAUDE.md`) et pour Codex (`.codex/AGENTS.md`).
- **BLOCKED : devbox OpenClaw**. La politique factory de nabla-openclaw (`scripts/factory/adapters.py legacy-guard` → `DEVBOX_REPROVISIONNEMENT_INTERDIT`) interdit de réinstaller la devbox. Quand le propriétaire l'autorise, installer depuis la workstation avec le ControlMaster ouvert :
  `for t in ops-run agent-index nabla-status; do ssh truenas "sudo -n install -D -o 1001 -g 1001 -m 0555 /dev/stdin /mnt/cpool/openclaw-devbox/home/bin/$t" < ~/bin/$t; done`
  Ajouter ensuite la même consigne dans `workspaces/coder/AGENTS.md` de nabla-openclaw. Sur la factory Kubernetes, ces outils passent par l'image du worker, pas par le HOME personnel.
- **À faire** : régénérer l'index par un timer `systemd --user` quotidien. Pour l'instant, c'est `nabla-status` qui le régénère quand il a plus de 24 h.
- **Corrections livrées dans les dépôts concernés** :
  - `.envrc` du site : mises à jour pip une fois par jour, pour que le terminal démarre sans Nexus ;
  - porte pre-push nabla-compose : verdict réutilisé pour le même SHA.
