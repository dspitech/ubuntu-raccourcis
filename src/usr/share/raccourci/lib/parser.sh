# shellcheck shell=bash
# parser.sh : lecture dynamique des raccourcis annotés (@desc, @cat, @usage).
# Aucune liste n'est maintenue en double : tout est extrait des fichiers.

rc_module_enabled() {
  local file="$1" n s
  n="${file##*/}"; n="${n%.sh}"; s="${n#*-}"
  case " ${RACCOURCI_DISABLED_MODULES:-} " in
    *" $n "*|*" $s "*) return 1 ;;
  esac
  return 0
}

# Liste les fichiers à analyser, un par ligne
rc_files() {
  local f
  for f in "$RC_MODULES_DIR"/*.sh; do
    if [ -f "$f" ] && rc_module_enabled "$f"; then printf '%s\n' "$f"; fi
  done
  if [ -f "$RC_CUSTOM_GLOBAL" ]; then printf '%s\n' "$RC_CUSTOM_GLOBAL"; fi
  if [ -f "$RC_CUSTOM_USER" ]; then printf '%s\n' "$RC_CUSTOM_USER"; fi
  return 0
}

# Catalogue TSV : categorie, nom, usage, description, commande, fichier
rc_catalog() {
  local files=() f
  while IFS= read -r f; do files+=("$f"); done < <(rc_files)
  if [ "${#files[@]}" -gt 0 ]; then
    awk -f "$RC_LIB_DIR/catalog.awk" "${files[@]}"
  fi
  return 0
}

# Filtre le catalogue lu sur l'entrée standard (tous les mots doivent correspondre)
rc_filter() {
  awk -F'\t' -v q="${1:-}" '
    BEGIN { n = split(tolower(q), w, /[ \t]+/) }
    {
      hay = tolower($1 " " $2 " " $3 " " $4 " " $5)
      ok = 1
      for (i = 1; i <= n; i++) if (w[i] != "" && index(hay, w[i]) == 0) { ok = 0; break }
      if (ok) print
    }'
}

rc_norm_cat() {
  case "$1" in
    sys|system|systeme|admin) printf 'system' ;;
    file|files|fichiers|fichier) printf 'files' ;;
    net|network|reseau|ssh|security) printf 'network' ;;
    user|users|utilisateurs) printf 'users' ;;
    disks|disk|disque|disques) printf 'disk' ;;
    save|backup|backups|sauvegarde|sauvegardes) printf 'backup' ;;
    log|logs|journaux) printf 'logs' ;;
    tool|tools|outils) printf 'tools' ;;
    perso|custom|personnel) printf 'custom' ;;
    *) printf '%s' "$1" ;;
  esac
}

rc_is_category() {
  local c
  c="$(rc_norm_cat "$1")"
  case " $RC_CATEGORIES " in *" $c "*) return 0 ;; esac
  return 1
}

rc_cat_title() {
  case "$1" in
    apt) printf 'Paquets (APT)' ;;
    system) printf 'Système, services et matériel' ;;
    files) printf 'Fichiers, droits et archives' ;;
    network) printf 'Réseau, sécurité et SSH' ;;
    docker) printf 'Docker et conteneurs' ;;
    git) printf 'Git' ;;
    web) printf 'Web, Nginx et certificats' ;;
    users) printf 'Utilisateurs et sessions' ;;
    disk) printf 'Disques et stockage' ;;
    backup) printf 'Sauvegardes' ;;
    logs) printf 'Journaux et diagnostic' ;;
    tools) printf 'Outils divers' ;;
    custom) printf 'Raccourcis personnalisés' ;;
    *) printf '%s' "$1" ;;
  esac
}

# Affiche une entrée : rc_print_entry cat usage desc cmd [afficher_cmd]
rc_print_entry() {
  printf '  %s%-28s%s %s\n' "$C_GREEN" "$2" "$C_RESET" "$3"
  if [ "${5:-0}" = "1" ]; then
    printf '  %s%-28s $ %s%s\n' "$C_DIM" "" "$4" "$C_RESET"
  fi
}
