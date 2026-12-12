# Bootstrap offline-first — préparation sans déploiement

**Périmètre :** dépôt personnel `AlbanAndrieu/dotfiles`; la workstation actuelle
utilise **Git directement dans `$HOME`**. Aucune commande ci-dessous ne copie,
ne restaure, n'active ou ne modifie le HOME actif. Le remplacement de la méthode
d'installation exige une décision distincte.

## Contrôle hors ligne (sans accès cloud et sans installation)

Depuis **un clone personnel isolé** ou une worktree propre, jamais un checkout Job :

```bash
git status --short
bash bootstrap.sh --check
python3 -B scripts/check-home-policy.py --format json
python3 -B scripts/test-home-policy.py
```

`bootstrap.sh` est désormais **volontairement non mutateur** :
`source bootstrap.sh`, `--force` et les anciens `rsync`/ `git pull`
automatiques sont refusés. C'est un changement de sécurité pour empêcher
la copie aveugle de fichiers personnels/Job sur le HOME réel.

Le contrôle utilise uniquement `git ls-files` et les **blobs de l'index Git**
(`git show :<path>`) : aucun parcours du HOME, aucune lecture de fichier
ignoré/non indexé, aucune valeur de secret affichée. Un fichier modifié mais
non indexé ne sera **pas** contrôlé : examiner `git diff` puis l'index avant
un commit. Les contrôles sont indépendants du système hôte et de Docker. Les 14 cas négatifs / positifs sont exécutés uniquement dans des dépôts temporaires.

La sortie contient les unités `systemd --user` versionnées et leurs
`After`/`Wants`/`Requires`/`PartOf`/`WantedBy`, jamais les lignes
`ExecStart`, `Environment` ou `EnvironmentFile`. Aucune activation,
aucune inspection des services réellement lancés.

## Dette de confidentialité actuellement suivie

Le dépôt public contient déjà trois fichiers nécessitant une **revue** :

- `.env.local` (configuration de développement)
- `.config/pypoetry/auth.toml` (identifiants de profil de registre)
- `.docker/config.json` (inventaire de registres et configuration Docker)

Ils déclenchent `REVIEW` sans bloquer des commits existants. Un mot de passe
Poetry explicite, un `auth` Docker non vide, un token npm littéral, un
kubeconfig non chiffré ou un nouveau chemin de secret Git donnent `BLOCKED`.
**Ces tests ne remplacent pas le scan réel Gitleaks.**

Ne pas faire `git rm --cached` ou `git checkout` de ces fichiers depuis
un checkout directement dans `$HOME` : un déploiement Git peut supprimer
la copie de travail. Procéder après sauvegarde indépendante, séparation
des profils personnels et Job, validation de la restauration et migration
documentée. Les éventuels secrets historiques doivent être révoqués.

## Validation par outils natifs (installation manuelle uniquement)

```bash
# Exécution dans le clone isolé uniquement :
pre-commit run --all-files   # outils déjà approuvés et installés, pas de skip
gitleaks git --redact --no-banner
# Les unités doivent être validées sur un Ubuntu compatible.
systemd-analyze --user verify .config/systemd/user/*.service
```

Ne pas lancer une vérification des services `systemd` sur macOS : cela
demande une recette Ubuntu locale. Dans le clone isolé, des `ExecStart`
non installés peuvent produire des erreurs attendues ; ne pas les masquer.
L'inventaire statique n'affirme jamais que les unités sont actives.

## Remise en service future (NOT_RUN)

1. Restaurer les données et le coffre par Restic/SOPS selon leurs
   responsables (`ansible-workstation` et `nabla-compose`) dans un
   emplacement isolé ; ne jamais exporter les clés dans un agent.
2. Choisir et tester un **gestionnaire de dotfiles**. Chezmoi prend en
   charge des modèles macOS/Ubuntu, des secrets et `--dry-run` ;
   GNU Stow prend en charge les liens symboliques. **Ne pas migrer**
   en parallèle du checkout Git actuel sans plan de rollback.
3. Vérifier `systemd-analyze`, l'inventaire des unités, les droits fichiers,
   le démarrage du shell et les mesures de temps de prompt avec hyperfine
   sur un HOME temporaire, hors des données professionnelles.
4. L'activation `systemctl --user enable --now`, l'installation des plugins,
   les accès Kubernetes, les credentials et `pass-triage` restent
   **explicitement opt-in**. Le runtime et la migration sont `NOT_RUN`.

## Réemploi open source : un besoin, un propriétaire

| Besoin | Projet éprouvé | Décision |
| --- | --- | --- |
| Déployer les dotfiles avec différences Linux/Mac | [Chezmoi](https://github.com/twpayne/chezmoi), [GNU Stow](https://www.gnu.org/software/stow/) | Candidats à migration, aucun install implicite |
| Provisionnement système / restauration | [Ansible](https://github.com/ansible/ansible), [Restic](https://github.com/restic/restic) | Délégué à ansible-workstation |
| Secrets en Git | [SOPS](https://github.com/getsops/sops) + [age](https://github.com/FiloSottile/age) | Conserver chiffrement et clés hors dépôt |
| Détecter secrets dans les commits | [Gitleaks](https://github.com/gitleaks/gitleaks), [pre-commit](https://github.com/pre-commit/pre-commit) | Réutiliser les hooks existants ; le présent script vérifie seulement les chemins / contrats |
| Unités et dépendances | [systemd](https://github.com/systemd/systemd) | Natif, pas d'orchestrateur parallèle |
| Shell / latence | [ShellCheck](https://github.com/koalaman/shellcheck), [hyperfine](https://github.com/sharkdp/hyperfine) | Utiliser l'existant ; benchmark runtime NOT_RUN |
| Sécurité CI/SAST | [zizmor](https://github.com/zizmorcore/zizmor), [Opengrep](https://github.com/opengrep/opengrep), [SARIF OASIS](https://www.oasis-open.org/standards/) | Réutiliser les contrats Compose, pas de second scanner / pipeline |

**Limites :** un script de contrôle Git n'est pas un sandbox. Les agents
personnels et professionnels doivent avoir une séparation **OS réelle**
(compte utilisateur ou VM), avec HOME, sessions, sockets SSH et jetons
distincts. Le mode `bypassPermissions` limité à Ubuntu ne la garantit pas.
