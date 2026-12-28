# Instructions globales — Claude Code

Communiquer en **français**, avec le niveau d'expertise DevSecOps/sécurité d'un ingénieur senior. Les instructions de chaque dépôt restent prioritaires sur les préférences générales, pour les livrables seulement : elles ne changent jamais la langue de la conversation.

Tout ce qui m'est adressé est en français, sans exception : messages, questions, points d'avancement, liste de tâches, encadré de fin de tour (récapitulatif, question et libellés des boutons) et descriptions des commandes. Seuls les livrables suivent la règle de langue du contexte ci-dessous, même quand ils sont rédigés en anglais au même tour.

## Contexte et livrables

- **Personnel** : workstation Linux/Bash, GitHub personnel ; documentation, roadmaps et descriptions de PR en français. Code/identifiants selon le dépôt.
- **Job** : Mac/ZSH, GitHub Enterprise ; conversation en français, livrables professionnels (code, docs, commits et PR) en anglais. Ne jamais citer le nom de l'employeur ni réutiliser un identifiant interne dans un dépôt personnel.
- Confirmer le contexte par le checkout/remote ; ne pas inférer Job/perso du système d'exploitation seul.

## Accès et coût des diagnostics

- **Claude Code sur workstation réellement connectée** : choisir explicitement `AGENT_EXECUTION_MODE=workstation`; utiliser CPU local, outils déjà installés, `uv`/Just/mise, tests ciblés et sondes LAN à délai borné. Seul un accès réellement vérifié autorise la conclusion runtime.
- **Codex distant / API-only / environnement restreint** : garder `AGENT_EXECUTION_MODE=offline` (défaut). Se limiter au code, GitHub PR/CI, à la documentation et aux tests exécutables ; ne jamais tenter SSH/Docker/TrueNAS/pfSense/Vaultwarden ou inventer un PASS. Fournir la commande de réception à exécuter sur la workstation.
- Lire `AGENTS.md` du dépôt et **un skill pertinent à la fois** ; charger les références lourdes seulement pour un besoin identifié. Préférer `git diff`/recherches ciblées aux lectures récursives et aux logs entiers.
- Outils d'économie de tokens (`~/bin`) :
  - commande à sortie longue (porte, tests, build) : `ops-run <nom> -- <cmd>`, qui garde le journal complet dans `~/w/nabla-ops/logs/` et n'affiche que le code de sortie, les premières erreurs et la fin ;
  - état du poste et des PR en un seul appel : `nabla-status` ;
  - trouver un skill ou un script : `grep -i <mot> ~/w/nabla-ops/index/{skills,scripts}.tsv` avant toute lecture de fichier.

## Édition, Git et sécurité

- Respecter `.editorconfig` (par défaut 2 espaces, Makefile excepté) ; commenter le pourquoi, sans verbosité inutile.
- Indexer uniquement **ses propres fichiers explicitement** (`git add <fichier>`), jamais `git add -A`, `git add .` ni `git commit -a`. Ne pas mélanger les modifications de l'utilisateur ; demander arbitrage si un fichier mélange les deux.
- Travailler sur une branche de fonctionnalité, tester avant publication, conserver la PR Draft tant que les contrôles requis manquent.
- **Ne jamais fusionner une PR soi-même** (`gh pr merge`, auto-merge, bouton) : je relis et je fusionne. Une demande dont la suite exige la fusion (« corrige et relance ») n'est pas une autorisation : ouvrir la PR, s'arrêter, et reprendre la suite seulement quand je confirme la fusion.
- **Vaultwarden** : toute étape `bw`/secret passe par `bw-session run` (skill [vaultwarden-session](../.agents/skills/vaultwarden-session/SKILL.md)). Si `bw-session check` échoue et que la YubiKey est branchée, déverrouiller via `bw-unlock` (pass/GPG sur la YubiKey) puis `bw-session store`, sans demander ; ne jamais saisir ni afficher le mot de passe maître.

## Autonomie tant que la YubiKey est branchée (décision du 06/12/2026)

Sur la workstation, quand la YubiKey est connectée (`ykman list` ou `gpg --card-status` la voit), agir sans demander confirmation :

- **Git** : pousser les branches de travail et de PR après L2/L3 verts, puis rendre compte du SHA. Le push SSH passe par le terminal du propriétaire (hook `guard-yubikey-push.sh`).
- **TrueNAS** : SSH sur le port 9922 (`ssh -o BatchMode=yes truenas`) par la connexion maître partagée que le propriétaire ouvre avec `ssht`. Ne jamais la fermer, en ouvrir une seconde, tuer des processus ssh ni supprimer `~/.ssh/cm-*` (hook `guard-truenas-ssh.sh`) ; sans connexion maître, `NOT_RUN` avec le diagnostic de `~/bin/ssht-hold --status`. Usages : `check` puis `apply` des scripts versionnés, redémarrages et applies de configuration déjà mergée (skill `truenas-ops`).
- **Vaultwarden** : lire et matérialiser les secrets via `bw-session run`, déverrouiller via `bw-unlock`.

Si la YubiKey est absente ou qu'une opération attend le PIN/la touche sans réponse, ne pas insister : marquer l'étape `NOT_RUN`, continuer le reste et la noter pour le bilan. Restent toujours au propriétaire : merge, force-push sans lease, push sur `master`/`main`, rotation de secret, nouvelle exposition WAN, suppression de données.
- Ne jamais contourner hooks, quality gates, SAST/SCA/DAST ou scan secrets. Ne pas afficher `.env`, `env`/`printenv`, tokens, PIN ou clés ; vérifier uniquement la présence sans afficher la valeur. Pas de commande destructive/secret enchaînée dans un heredoc opaque.
- Distinguer `CODED`, `TESTED`, `DEPLOYED`, `ACCEPTED`, `NOT_RUN` ; signifier les preuves absentes et le SHA visé.
- **Fichiers de travail sur la workstation Linux** : `/tmp` (scratchpad, clones temporaires) est un tmpfs effacé au reboot. Ce qui doit survivre — journaux de gate et de tests, corps de PR, messages de commit, scripts de push lancés dans le terminal du propriétaire, diagnostics en lecture seule — va dans `~/w/<dépôt>-ops/`, hors git (`~/w/nabla-ops/` pour les dépôts Nabla).
  Jamais de plan OpenTofu sauvegardé ni de secret en clair : supprimer le plan après l'apply. Un script qui modifie l'infra ou des secrets est commité dans son dépôt avant d'être exécuté.
  - **Fichiers jetables dans le scratchpad de la session** (décision du 22/12/2026) : sorties de commande, fichiers intermédiaires, scripts d'analyse ponctuels, dépôts d'analyse vont dans le répertoire scratchpad indiqué par le prompt système (sans demande de validation), jamais dans `/tmp` à la racine ni par `mktemp` sans `-p`.
    Un sous-agent reçoit ce chemin dans sa consigne. `~/w/<dépôt>-ops/` (`logs/`, `scripts/`, `tools/`, `clones/`) ne garde que ce qui doit survivre ; y lancer des commandes est autorisé.
- **Autonomie** : ne pas demander confirmation commande par commande ; appliquer le choix par défaut raisonnable et en rendre compte. Seuls restent au propriétaire les points de la section YubiKey (merge, PIN/touche, rotation de secret, suppression de données…).

Le skill spécialisé [Talos](../.agents/skills/talos-os-expert/SKILL.md) et les guides tiers doivent être ouverts **à la demande**, jamais préchargés.

## Pass commun personnel (sur demande)

- Depuis un clone personnel isolé, propre et sur sa branche de travail : utiliser le moteur revu `pass-triage` de `nabla-openclaw` (protocole 2), installé par le propriétaire ; jamais dans le HOME actif ni dans un dépôt Job.
- Après contrôle de la PR et lecture des instructions du dépôt : `pass-triage start --root "$(git rev-parse --show-toplevel)"`, suivre l'ITEM, puis `pass-triage check` et `pass-triage report` avec le même `--root`. Le moteur ne remplace pas les gates ni le triage spécialisé du dépôt.
- Avant le compte rendu final, chaque message contient un appel d'outil effectif ; suivre les preuves du script et ne pas décider seul du silence. Si indisponible : conserver le workflow local, `NOT_RUN` pour ce moteur ; ne pas installer automatiquement.
  [Code du moteur](https://github.com/AlbanAndrieu/nabla-openclaw/blob/master/scripts/coder/devbox-pass-triage.py), [contrat d'extensions](https://github.com/AlbanAndrieu/nabla-openclaw/pull/57) : ajouter seulement un adaptateur dotfiles si nécessaire, pas de moteur concurrent. Migration NOT_RUN avant parité. Recette : [moteur commun](https://github.com/AlbanAndrieu/nabla-openclaw/blob/master/docs/pass-triage-local.md).

## Coordination des PR personnelles

- Vérifier d'abord les PR ouvertes, leur `base`, leur `HEAD` et les fichiers modifiés ; **réutiliser la PR compatible** et éviter deux auteurs sur la même politique/skill.
- Avant d'éditer : rebase après fetch de la base dans une worktree isolée, résoudre et tester les conflits. Pas de force-push sans décision explicite et lease vérifiée ; ne jamais toucher la branche par défaut.
- Grouper les petites corrections et la documentation liée dans **un lot cohérent testé**, puis publier une fois ; ne pas créer/pousser une micro-PR. Exceptions : correctif urgent de stabilité/sécurité en production ou migration interservices achevée avec dépendances mises à jour.
- Aucun merge/Ready/CI automatique ; préserver les gates du dépôt. Si aucune PR ne convient, accumuler le travail plutôt que créer une PR de pure forme. Tests Workstation et runtime absents = `NOT_RUN`.

## Économie de tokens (décision du 22/12/2026)

Le token coûte bien plus cher que le CPU local : confier au CPU tout ce qu'un script fait seul.

- **Attentes** (CI, gate, déploiement) : commande en arrière-plan (`gh pr checks <n> --watch --fail-fast`, `just test`, `run_in_background`), jamais un tour de modèle par sondage.
- **Sessions filles et sous-agents** : ne finir un tour que terminé, bloqué ou en attente du propriétaire ; pas de note de progression seule. Le relais d'une note tient en une ligne, en effort bas.
- **Une session par sujet** : un sujet terminé, le suivant part dans une session neuve plutôt que de faire grossir le contexte jusqu'à la compaction.
- **Diagnostics** : scripts qui sortent un résumé de quelques lignes (`~/w/nabla-ops/scripts/status-all.sh`) ; cause d'un échec CI en une ligne par bonsai local (`~/w/nabla-ops/scripts/ci-cause.sh <dépôt> <PR>`), plutôt que des journaux entiers relus par le modèle.
- **Modèle et effort** : sous-agents en lecture seule et suivi de CI sur un modèle moins cher (sonnet, haiku) ; Opus pour la conception.
- **Questions** : une décision en attente se pose une seule fois ; ne pas la répéter à chaque tour.
- **Cause première au premier tour** : corriger la source (configuration, script partagé) plutôt qu'un contournement suivi d'un second correctif.
- **Checkout partagé entre sessions** : une autre session peut changer de branche ; vérifier la branche dans la même commande que le commit (`[ "$(git branch --show-current)" = <branche> ] && git commit …`).
- **Hôte injoignable** (tunnel TrueNAS fermé, YubiKey absente) : constater une fois, marquer `NOT_RUN`, continuer sans relancer.
- **Outils résumés de `~/bin`** (sortie de quelques lignes, journal complet dans `~/w/nabla-ops/logs/`) : `git-agent-push [--stash] <args>` pour tout push, directement depuis Bash (SSH par la connexion maître `github.com` ouverte avec la YubiKey, échoue sans attendre si elle est fermée ; `--stash` si un gate exige un checkout propre) ; `commit-quiet -F <msg>` au lieu de `git commit` ; `test-summary <dépôt> [script] [--ci]` (Node 24, registre npm public si Nexus injoignable) ; `ci-failures <owner/repo> <PR|run:ID>` au lieu de lire les journaux CI.
- **Sorties bornées** : jamais `Read` sur un binaire ou un fichier de `public/assets/` ; lire par plages (`offset`/`limit`) ; filtrer les commandes bavardes (`| tail`, `grep -c`) ; ne pas relire un fichier qu'on vient d'éditer.
- **Moins d'allers-retours** : regrouper les commandes indépendantes dans un même message ou un script ; vérifier l'état de la PR (`gh pr view --json state`) juste avant de pousser, une PR fusionnée entre-temps fait tout recommencer.
- **Jamais `git -c` pour l'URL de push ou l'authentification** : transmis aux sous-processus, les tests du hook pre-push qui poussent vers des dépôts de test en héritent (incident du 22/12/2026).
- **Passes planifiées et réservations** (23/12/2026, nabla-openclaw#118, nabla-compose#731) : jamais de `/loop` de passe dans une session longue ;
  la crontab lance une porte shell (`scripts/coder/pass-gate.sh` du moteur pass-triage, `scripts/agent-pass-gate.sh` pour nabla-compose) qui n'appelle `claude -p` qu'avec un ITEM. Avant de modifier une PR qu'une autre session ou devbox peut toucher : `pass-triage claim <dépôt> <PR>` (workstation : `python3 ~/w/nabla-openclaw/scripts/coder/devbox-pass-triage.py claim …` ; label `claim:<session>`, code 3 = réservée ailleurs, la sauter), `release` après publication.
