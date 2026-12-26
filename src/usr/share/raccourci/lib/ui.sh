# shellcheck shell=bash
# ui.sh : sélecteur interactif (fzf si disponible, menu Bash natif sinon).
# Interface interne : toute sortie visuelle va sur stderr ou /dev/tty, seule la
# sélection est écrite sur stdout (indispensable pour "raccourci ui --print").

# Sélection via fzf : sortie "nom<TAB>usage<TAB>commande"
rc_ui_fzf() {
  local data="$1" query="${2:-}" line
  line="$(printf '%s\n' "$data" | awk -F'\t' '{ printf "%-26s %-9s %s\t%s\t%s\t%s\n", $3, "[" $1 "]", $4, $2, $3, $5 }' |
    fzf --height=80% --layout=reverse --border --no-sort --query="$query" \
        --prompt='raccourci> ' \
        --header='Entrée : choisir   Échap : quitter   Saisir pour filtrer' \
        --delimiter=$'\t' --with-nth=1 \
        --preview='printf "%s\n" {4}' --preview-window=down:3:wrap)" || return 1
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | awk -F'\t' '{ print $2 "\t" $3 "\t" $4 }'
}

# Sélection via menu natif : sortie identique à rc_ui_fzf
rc_ui_menu() {
  local data="$1" query="${2:-}" input matches total start end page=0 per=15 row
  while true; do
    matches="$(printf '%s\n' "$data" | rc_filter "$query")"
    total="$(printf '%s' "$matches" | grep -c . || true)"
    start=$((page * per + 1))
    end=$((start + per - 1))
    {
      printf '\n%sRaccourcis%s' "$C_BOLD" "$C_RESET"
      [ -n "$query" ] && printf ' (filtre : %s)' "$query"
      printf ' : %s résultat(s), page %s\n' "$total" "$((page + 1))"
      if [ "$total" -gt 0 ]; then
        printf '%s\n' "$matches" | awk -F'\t' -v s="$start" -v e="$end" 'NR >= s && NR <= e { printf "%4d  %-26s [%s] %s\n", NR, $3, $1, $4 }'
      fi
      printf 'Mot-clé pour filtrer, numéro pour choisir, n/p pour changer de page, q pour quitter.\n'
    } >&2
    read -r -e -p 'raccourci> ' input </dev/tty || return 1
    case "$input" in
      q|Q|quit|exit) return 1 ;;
      n) if [ "$end" -lt "$total" ]; then page=$((page + 1)); fi ;;
      p) if [ "$page" -gt 0 ]; then page=$((page - 1)); fi ;;
      "") query=""; page=0 ;;
      *[!0-9]*) query="$input"; page=0 ;;
      *)
        if [ "$input" -ge 1 ] && [ "$input" -le "$total" ]; then
          row="$(printf '%s\n' "$matches" | sed -n "${input}p")"
          printf '%s\n' "$row" | awk -F'\t' '{ print $2 "\t" $3 "\t" $5 }'
          return 0
        fi
        printf 'Numéro invalide.\n' >&2
        ;;
    esac
  done
}

rc_cmd_ui() {
  local print_only=0 query="" data sel name usage cmd args="" line
  while [ $# -gt 0 ]; do
    case "$1" in
      --print) print_only=1 ;;
      *) query="${query:+$query }$1" ;;
    esac
    shift
  done
  [ -r /dev/tty ] || die "un terminal interactif est requis pour : raccourci ui"
  data="$(rc_catalog)"
  [ -n "$data" ] || die "aucun raccourci trouvé"
  if rc_has fzf; then
    sel="$(rc_ui_fzf "$data" "$query")" || return 0
  else
    sel="$(rc_ui_menu "$data" "$query")" || return 0
  fi
  [ -n "$sel" ] || return 0
  IFS=$'\t' read -r name usage cmd <<<"$sel"
  case "$usage" in
    *"<"*|*"["*)
      read -r -e -p "Arguments pour '$usage' (vide si aucun) > " args </dev/tty || return 0
      ;;
  esac
  line="$name${args:+ $args}"
  if [ "$print_only" = "1" ]; then
    printf '%s\n' "$line"
    return 0
  fi
  printf '%s$ %s%s\n' "$C_DIM" "$line" "$C_RESET" >&2
  rc_exec_line "$line"
}
