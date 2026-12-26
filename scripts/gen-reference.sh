#!/usr/bin/env bash
# gen-reference.sh : génère la référence Markdown des raccourcis depuis les annotations des modules.
# Usage : ./scripts/gen-reference.sh                  affiche la référence
#         ./scripts/gen-reference.sh --inject README.md   remplace le bloc entre les marqueurs
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOME_DIR="$ROOT/src/usr/share/raccourci"
ORDER="apt system files network docker git web users disk backup logs tools"

title() {
  case "$1" in
    apt) echo "Paquets (APT)" ;; system) echo "Système, services et matériel" ;;
    files) echo "Fichiers, droits et archives" ;; network) echo "Réseau, sécurité et SSH" ;;
    docker) echo "Docker et conteneurs" ;; git) echo "Git" ;; web) echo "Web, Nginx et certificats" ;;
    users) echo "Utilisateurs et sessions" ;; disk) echo "Disques et stockage" ;;
    backup) echo "Sauvegardes" ;; logs) echo "Journaux et diagnostic" ;; tools) echo "Outils divers" ;;
    *) echo "$1" ;;
  esac
}

generate() {
  local data c
  data="$(awk -f "$HOME_DIR/lib/catalog.awk" "$HOME_DIR"/modules/*.sh)"
  for c in $ORDER; do
    printf '#### %s (`%s`)\n\n| Raccourci | Description |\n|---|---|\n' "$(title "$c")" "$c"
    printf '%s\n' "$data" | awk -F'\t' -v c="$c" '$1 == c { u = $3; d = $4; gsub(/\|/, "\\|", u); gsub(/\|/, "\\|", d); printf "| `%s` | %s |\n", u, d }'
    printf '\n'
  done
  printf 'Total : **%s raccourcis**.\n' "$(printf '%s\n' "$data" | wc -l | tr -d ' ')"
}

if [ "${1:-}" = "--inject" ]; then
  file="${2:?fichier requis}"
  tmp="$(mktemp)"
  gen="$(mktemp)"
  generate > "$gen"
  awk -v gen="$gen" '
    /<!-- BEGIN REFERENCE -->/ { print; while ((getline line < gen) > 0) print line; skip = 1; next }
    /<!-- END REFERENCE -->/ { skip = 0 }
    !skip { print }
  ' "$file" > "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp" "$gen"
  echo "Référence injectée dans $file"
else
  generate
fi
