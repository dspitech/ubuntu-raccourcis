# shellcheck shell=bash
# commands.sh : list, search, run, which, stats, tip, conflicts, motd, version, repair.

rc_cmd_list() {
  local verbose=0 want="" data cats extra c cat name usage desc cmd file total=0 ncat=0
  while [ $# -gt 0 ]; do
    case "$1" in
      -v|--verbose) verbose=1 ;;
      -*) die "option inconnue : $1" ;;
      *) want="$(rc_norm_cat "$1")" ;;
    esac
    shift
  done
  if [ -n "$want" ] && ! rc_is_category "$want"; then
    die "catégorie inconnue : $want (valides : $RC_CATEGORIES)"
  fi
  data="$(rc_catalog)"
  [ -n "$data" ] || die "aucun raccourci trouvé dans $RC_MODULES_DIR"
  cats="$(printf '%s\n' "$data" | cut -f1 | sort -u)"
  extra="$(printf '%s\n' "$cats" | while IFS= read -r c; do case " $RC_CATEGORIES " in *" $c "*) ;; *) printf '%s ' "$c" ;; esac; done)"
  # shellcheck disable=SC2086
  for c in $RC_CATEGORIES $extra; do
    printf '%s\n' "$cats" | grep -qxF "$c" || continue
    if [ -n "$want" ] && [ "$c" != "$want" ]; then continue; fi
    ncat=$((ncat + 1))
    printf '\n%s%s%s %s[%s]%s\n' "$C_BOLD$C_CYAN" "$(rc_cat_title "$c")" "$C_RESET" "$C_DIM" "$c" "$C_RESET"
    while IFS=$'\t' read -r cat name usage desc cmd file; do
      [ "$cat" = "$c" ] || continue
      rc_print_entry "$cat" "$usage" "$desc" "$cmd" "$verbose"
      total=$((total + 1))
    done <<<"$data"
  done
  printf '\n%s%d raccourcis, %d catégorie(s).%s  raccourci search <mot> pour chercher, raccourci ui (ou r) pour la recherche interactive.\n' "$C_DIM" "$total" "$ncat" "$C_RESET"
}

rc_cmd_search() {
  [ $# -gt 0 ] || die "usage : raccourci search <mot-clé>"
  local q="$*" res n cat name usage desc cmd file
  res="$(rc_catalog | rc_filter "$q")"
  if [ -z "$res" ]; then
    warn "aucun résultat pour : $q"
    return 1
  fi
  n="$(printf '%s\n' "$res" | wc -l)"
  printf '%s%s résultat(s) pour "%s"%s\n\n' "$C_BOLD" "$n" "$q" "$C_RESET"
  while IFS=$'\t' read -r cat name usage desc cmd file; do
    printf '  %s%-28s%s %s[%s]%s %s\n' "$C_GREEN" "$usage" "$C_RESET" "$C_MAGENTA" "$cat" "$C_RESET" "$desc"
    printf '  %s%-28s $ %s%s\n' "$C_DIM" "" "$cmd" "$C_RESET"
  done <<<"$res"
}

rc_name_exists() {
  rc_catalog | awk -F'\t' -v n="$1" '$2 == n { f = 1 } END { exit !f }'
}

# Exécute une ligne de commande dans un shell enfant où les raccourcis sont chargés
rc_exec_line() {
  RACCOURCI_FORCE=1 RACCOURCI_HOME="$RACCOURCI_HOME" bash --noprofile --norc -c \
    'shopt -s expand_aliases; . "$RACCOURCI_HOME/raccourci.sh"; eval "$1"' raccourci "$1"
}

rc_cmd_run() {
  [ $# -gt 0 ] || die "usage : raccourci run <nom> [arguments]"
  local name="$1" line a
  shift
  rc_name_exists "$name" || die "raccourci inconnu : $name (voir : raccourci search $name)"
  line="$name"
  for a in "$@"; do line="$line $(printf '%q' "$a")"; done
  rc_exec_line "$line"
}

rc_cmd_which() {
  [ $# -eq 1 ] || die "usage : raccourci which <nom>"
  local row file
  row="$(rc_catalog | awk -F'\t' -v n="$1" '$2 == n { r = $0 } END { print r }')"
  [ -n "$row" ] || die "raccourci inconnu : $1"
  file="$(printf '%s' "$row" | cut -f6)"
  printf '%s%s%s  (%s)\n\n' "$C_BOLD" "$1" "$C_RESET" "$file"
  awk -v n="$1" '
    p == 0 && (index($0, n "()") == 1 || index($0, n " ()") == 1) { p = 1; print; if ($0 ~ /\}[ \t]*$/) exit; next }
    p == 0 && (index($0, "alias " n "=") == 1 || index($0, "alias -- " n "=") == 1) { print; exit }
    p == 1 { print; if ($0 ~ /^\}/) exit }' "$file"
}

rc_cmd_stats() {
  rc_catalog | cut -f1 | sort | uniq -c | sort -rn | while read -r n c; do
    printf '  %-10s %s\n' "$c" "$n"
  done
  printf '  %-10s %s\n' "total" "$(rc_catalog | wc -l)"
}

rc_cmd_tip() {
  local row
  row="$(rc_catalog | shuf -n 1)"
  [ -n "$row" ] || return 0
  printf '%sAstuce :%s %s%s%s  %s\n' "$C_BOLD" "$C_RESET" "$C_GREEN" "$(printf '%s' "$row" | cut -f3)" "$C_RESET" "$(printf '%s' "$row" | cut -f4)"
}

rc_cmd_names() {
  rc_catalog | cut -f2
}

# Raccourcis qui masquent une commande système existante
rc_conflicts_list() {
  local cat name rest p
  while IFS=$'\t' read -r cat name rest; do
    p="$(type -P -- "$name" 2>/dev/null || true)"
    if [ -n "$p" ]; then printf '%s\t%s\n' "$name" "$p"; fi
  done < <(rc_catalog)
  return 0
}

rc_cmd_conflicts() {
  local data name path
  data="$(rc_conflicts_list)"
  if [ -z "$data" ]; then
    ok "aucun raccourci ne masque une commande existante"
    return 0
  fi
  say "Raccourcis qui masquent une commande système dans votre shell interactif :"
  say "(la commande d'origine reste accessible via son chemin complet ou avec : command <nom>)"
  say ""
  while IFS=$'\t' read -r name path; do
    printf '  %s%-12s%s masque %s\n' "$C_YELLOW" "$name" "$C_RESET" "$path"
  done <<<"$data"
  say ""
  say "Pour désactiver un module entier : raccourci config set RACCOURCI_DISABLED_MODULES \"06-git\""
}

rc_cmd_motd() {
  if [ -x /etc/update-motd.d/99-raccourci ]; then
    /etc/update-motd.d/99-raccourci
  else
    die "bannière introuvable : /etc/update-motd.d/99-raccourci"
  fi
}

rc_cmd_repair() {
  if [ "$(id -u)" -ne 0 ]; then
    exec sudo "$0" repair
  fi
  # shellcheck source=/dev/null
  . "$RC_LIB_DIR/integrate.sh"
  rc_integrate_apply
  [ -f /etc/update-motd.d/99-raccourci ] && chmod 0755 /etc/update-motd.d/99-raccourci
  ok "intégration réappliquée (/etc/bash.bashrc, /etc/zsh/zshrc, bannière)"
  say "Ouvrez un nouveau terminal pour en profiter."
}

rc_cmd_version() {
  local method="manuelle"
  if rc_is_dpkg_installed; then method="paquet Debian"; fi
  printf 'raccourci %s\n' "$RC_VERSION"
  printf 'installation : %s (%s)\n' "$method" "$RACCOURCI_HOME"
  printf 'dépôt        : https://github.com/%s\n' "$RACCOURCI_GITHUB_REPO"
}
