#!/usr/bin/env bash
# set-owner.sh : remplace le dépôt GitHub par défaut dans tout le projet.
# Usage : ./scripts/set-owner.sh moncompte/mon-depot
set -euo pipefail

NEW="${1:-}"
case "$NEW" in
  */*) ;;
  *) echo "Usage : $0 compte/depot" >&2; exit 1 ;;
esac
OLD_REPO="raccourci-project/ubuntu-raccourcis"
OLD_PAGES="raccourci-project.github.io/ubuntu-raccourcis"
NEW_OWNER="${NEW%%/*}"
NEW_NAME="${NEW##*/}"
NEW_PAGES="${NEW_OWNER}.github.io/${NEW_NAME}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT"
grep -rlF -e "$OLD_REPO" -e "$OLD_PAGES" --exclude-dir=.git --exclude-dir=dist --exclude=set-owner.sh . | while IFS= read -r f; do
  sed -i -e "s|$OLD_PAGES|$NEW_PAGES|g" -e "s|$OLD_REPO|$NEW|g" "$f"
  echo "mis à jour : $f"
done
echo "Dépôt par défaut : $NEW   (pages : https://$NEW_PAGES)"
