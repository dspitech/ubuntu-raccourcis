# Contribuer à raccourci

Merci de votre intérêt. Les contributions sont les bienvenues : nouveaux raccourcis, corrections, documentation.

## Ajouter un raccourci

1. Ouvrez le module du domaine concerné dans `src/usr/share/raccourci/modules/` (ou créez `NN-domaine.sh`).
2. Ajoutez la fonction juste sous ses annotations :

```bash
# @desc: Description courte en français
# @cat: categorie
# @usage: nom <argument obligatoire> [argument optionnel]
nom() {
  _rc_need 'nom <argument>' "${1:-}" || return 1
  _rc_sudo commande "$1"
}
```

Aucune autre liste n'est à mettre à jour : `raccourci list`, `search`, `ui`, la bannière et la
référence du README lisent directement ces annotations.

## Règles de code

- Les modules sont sourcés dans le shell interactif de l'utilisateur : jamais de `set -e`, `set -u` ni de changement d'option du shell.
- Compatibilité bash et zsh : pas de tableaux, pas de `local path`, pas de globs susceptibles de ne rien trouver, pas de découpage de variable non protégée.
- Variables locales avec `local`, préfixées par `_` pour éviter les collisions.
- Les fonctions internes commencent par `_rc_` et n'ont pas d'annotation `@desc`.
- Les actions destructrices passent par `_rc_confirm`. Les actions root passent par `_rc_sudo`.
- Pas de tirets longs ni d'emojis dans le code, la documentation ou les messages.
- Le code doit passer ShellCheck.

## Tester

```bash
make lint     # ShellCheck
make test     # suite de tests
make deb      # construit dist/raccourci_<version>_all.deb
```

## Publier une version

1. Modifier `src/usr/share/raccourci/VERSION` et `CHANGELOG.md`.
2. `git tag vX.Y.Z && git push --tags` : la CI construit le paquet, publie la release et met à jour le dépôt APT.
