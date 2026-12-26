# Changelog

Toutes les évolutions notables de ce projet sont consignées ici.
Le format suit Keep a Changelog et le versionnage suit SemVer.

## [1.0.0]

### Ajouté
- Plus de 160 raccourcis répartis en 12 modules : apt, system, files, network, docker, git, web, users, disk, backup, logs, tools.
- CLI `raccourci` : list, search, ui, run, which, add, remove, edit, export, import, doctor, conflicts, stats, tip, motd, config, update, uninstall, repair, version.
- Sélecteur interactif `r` (fzf, avec repli sur un menu Bash natif).
- Bannière de connexion dynamique `/etc/update-motd.d/99-raccourci`.
- Intégration bash et zsh pour root, les utilisateurs existants et futurs.
- Complétion TAB pour bash et zsh, page de manuel.
- Paquet Debian, scripts `install.sh` et `uninstall.sh`, dépôt APT sur GitHub Pages, CI/CD GitHub Actions.
- Désinstallation intégrée : `raccourci uninstall [--purge] [--user-data] [--all-users]`.

### Corrigé avant la première publication
- Droits d'exécution rétablis automatiquement par le Makefile.
- `bketc` : sauvegarde de /etc possible sans être root, archives créées en 0600.
- `fwon` : autorise tous les ports SSH configurés avant d'activer UFW.
- Workflow de release : environnement GitHub Pages déclaré.
