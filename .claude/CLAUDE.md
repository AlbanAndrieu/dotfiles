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

## Édition, Git et sécurité

- Respecter `.editorconfig` (par défaut 2 espaces, Makefile excepté) ; commenter le pourquoi, sans verbosité inutile.
- Indexer uniquement **ses propres fichiers explicitement** (`git add <fichier>`), jamais `git add -A`, `git add .` ni `git commit -a`. Ne pas mélanger les modifications de l'utilisateur ; demander arbitrage si un fichier mélange les deux.
- Travailler sur une branche de fonctionnalité, tester avant publication, conserver la PR Draft tant que les contrôles requis manquent.
- **Ne jamais fusionner une PR soi-même** (`gh pr merge`, auto-merge, bouton) : je relis et je fusionne. Une demande dont la suite exige la fusion (« corrige et relance ») n'est pas une autorisation : ouvrir la PR, s'arrêter, et reprendre la suite seulement quand je confirme la fusion.
- **Vaultwarden** : toute étape `bw`/secret passe par `bw-session run` (skill [vaultwarden-session](../.agents/skills/vaultwarden-session/SKILL.md)). Si `bw-session check` échoue et que la YubiKey est branchée, déverrouiller via `bw-unlock` (pass/GPG sur la YubiKey) puis `bw-session store`, sans demander ; ne jamais saisir ni afficher le mot de passe maître.

## Autonomie tant que la YubiKey est branchée (décision du 06/12/2026)

Sur la workstation, quand la YubiKey est connectée (`ykman list` ou `gpg --card-status` la voit), agir sans demander confirmation :

- **Git** : pousser les branches de travail et de PR après L2/L3 verts, puis rendre compte du SHA. Pousser avec `git-agent-push` (mêmes arguments que `git push`) : SSH si une connexion maître est ouverte, sinon HTTPS avec le jeton `gh`, sans invite. Ne jamais demander au propriétaire de pousser ni passer par son terminal (décision du 17/12/2026, hook `guard-terminal-push.sh`).
- **TrueNAS** : SSH (`ssh truenas`, ControlMaster `ssht`) pour lectures, `check` puis `apply` des scripts versionnés, redémarrages et applies de configuration déjà mergée (skill `truenas-ops`).
- **Vaultwarden** : lire et matérialiser les secrets via `bw-session run`, déverrouiller via `bw-unlock`.

Si la YubiKey est absente ou qu'une opération attend le PIN/la touche sans réponse, ne pas insister : marquer l'étape `NOT_RUN`, continuer le reste et la noter pour le bilan. Restent toujours au propriétaire : merge, force-push sans lease, push sur `master`/`main`, rotation de secret, nouvelle exposition WAN, suppression de données.
- Ne jamais contourner hooks, quality gates, SAST/SCA/DAST ou scan secrets. Ne pas afficher `.env`, `env`/`printenv`, tokens, PIN ou clés ; vérifier uniquement la présence sans afficher la valeur. Pas de commande destructive/secret enchaînée dans un heredoc opaque.
- Distinguer `CODED`, `TESTED`, `DEPLOYED`, `ACCEPTED`, `NOT_RUN` ; signifier les preuves absentes et le SHA visé.
- **Fichiers de travail sur la workstation Linux** : `/tmp` (scratchpad, clones temporaires) est un tmpfs effacé au reboot. Ce qui doit survivre — journaux de gate et de tests, corps de PR, messages de commit, scripts de push lancés dans le terminal du propriétaire, diagnostics en lecture seule — va dans `~/w/<dépôt>-ops/`, hors git (`~/w/nabla-ops/` pour les dépôts Nabla).
  Jamais de plan OpenTofu sauvegardé ni de secret en clair : supprimer le plan après l'apply. Un script qui modifie l'infra ou des secrets est commité dans son dépôt avant d'être exécuté.
  - **Ne pas utiliser le `/tmp` privé de la session** (scratchpad `/tmp/user/<uid>/claude-*`, `mktemp` par défaut) : chaque accès y déclenche une demande de validation inutile. Tout fichier de travail, même jetable (schémas, sorties de commande, fichiers intermédiaires, binaires de contrôle), va dans `~/w/<dépôt>-ops/` (`~/w/nabla-ops/` pour Nabla) : `logs/`, `scripts/`, `tools/`, `clones/` ; `mktemp -p ~/w/nabla-ops/tmp` pour un fichier temporaire, supprimé après usage.

Le skill spécialisé [Talos](../.agents/skills/talos-os-expert/SKILL.md) et les guides tiers doivent être ouverts **à la demande**, jamais préchargés.

## Pass commun personnel (sur demande)

- Depuis un clone personnel isolé, propre et sur sa branche de travail : utiliser le moteur revu `pass-triage` de `nabla-openclaw` (protocole 2), installé par le propriétaire ; jamais dans le HOME actif ni dans un dépôt Job.
- Après contrôle de la PR et lecture des instructions du dépôt : `pass-triage start --root "$(git rev-parse --show-toplevel)"`, suivre l'ITEM, puis `pass-triage check` et `pass-triage report` avec le même `--root`. Le moteur ne remplace pas les gates ni le triage spécialisé du dépôt.
- Avant le compte rendu final, chaque message contient un appel d'outil effectif ; suivre les preuves du script et ne pas décider seul du silence. Si indisponible : conserver le workflow local, `NOT_RUN` pour ce moteur ; ne pas installer automatiquement.
  [Code du moteur](https://github.com/AlbanAndrieu/nabla-openclaw/blob/master/scripts/coder/devbox-pass-triage.py), [contrat d'extensions](https://github.com/AlbanAndrieu/nabla-openclaw/pull/57) : ajouter seulement un adaptateur dotfiles si nécessaire, pas de moteur concurrent. Migration NOT_RUN avant parité. Recette : [moteur commun](https://github.com/AlbanAndrieu/nabla-openclaw/blob/master/docs/pass-triage-local.md).

## Coordination des PR personnelles

- Vérifier d'abord les PR ouvertes, leur `base`, leur `HEAD` et les fichiers modifiés ; **réutiliser la PR compatible** et éviter deux auteurs sur la même politique/skill.
- Avant d'éditer : rebase après fetch de la base dans une worktree isolée, résoudre et tester les conflits. **Sur session cloud/distante (Codex)** : pas de force-push sans décision explicite et lease vérifiée (coordination entre agents distants qui ne partagent pas le checkout). **Sur la workstation connectée** (espaces de travail partagés par le propriétaire, un seul auteur à la fois) : un force-push avec lease vérifiée sur une branche de fonctionnalité/PR relève de l'autonomie, sans demander. Ne jamais toucher ni force-push la branche par défaut (`master`/`main`), dans aucun mode.
- Grouper les petites corrections et la documentation liée dans **un lot cohérent testé**, puis publier une fois ; ne pas créer/pousser une micro-PR. Exceptions : correctif urgent de stabilité/sécurité en production ou migration interservices achevée avec dépendances mises à jour.
- Aucun merge/Ready/CI automatique ; préserver les gates du dépôt. Si aucune PR ne convient, accumuler le travail plutôt que créer une PR de pure forme. Tests Workstation et runtime absents = `NOT_RUN`.
- **Corps de PR** : charger le skill `mattpocock-skills:pr` avant de rédiger ou réécrire une description de PR, et la rédiger **en français**, titres compris (`## Résumé`, `## Preuves` avec **Avant** / **Après**, `## Risque de fusion` avec **Porte** réversible ou irréversible et **Rayon d'impact**), en gardant les preuves exigées par le dépôt (contrôles réellement exécutés, `NOT_RUN`, SHA). En contexte Job, la description reste en anglais.
