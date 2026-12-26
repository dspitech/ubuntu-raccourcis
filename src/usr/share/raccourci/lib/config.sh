# shellcheck shell=bash
# config.sh : lecture et écriture de la configuration.

RC_CONFIG_KEYS="RACCOURCI_MOTD RACCOURCI_MOTD_SERVICES RACCOURCI_MOTD_SHORTCUTS RACCOURCI_DISABLED_MODULES RACCOURCI_COLOR RACCOURCI_BACKUP_DIR RACCOURCI_BACKUP_KEEP RACCOURCI_GITHUB_REPO"

rc_config_known() {
  case " $RC_CONFIG_KEYS " in *" $1 "*) return 0 ;; esac
  return 1
}

rc_config_validate() { # cle valeur
  case "$1" in
    RACCOURCI_MOTD) case "$2" in 0|1) ;; *) die "RACCOURCI_MOTD vaut 0 ou 1" ;; esac ;;
    RACCOURCI_COLOR) case "$2" in auto|always|never) ;; *) die "RACCOURCI_COLOR vaut auto, always ou never" ;; esac ;;
    RACCOURCI_BACKUP_KEEP) case "$2" in ''|*[!0-9]*) die "RACCOURCI_BACKUP_KEEP doit être un entier" ;; esac ;;
  esac
  case "$2" in *"'"*|*$'\n'*) die "la valeur ne doit contenir ni apostrophe ni saut de ligne" ;; esac
  return 0
}

rc_config_set() {
  local key="${1:-}" value="${2:-}" system=0 file tmp
  [ $# -ge 2 ] || die "usage : raccourci config set <CLE> <valeur> [--system]"
  [ "${3:-}" = "--system" ] && system=1
  rc_config_known "$key" || die "clé inconnue : $key (valides : $RC_CONFIG_KEYS)"
  case "$key" in RACCOURCI_MOTD*) system=1 ;; esac
  rc_config_validate "$key" "$value"
  tmp="$(mktemp)"
  if [ "$system" = "1" ]; then file="$RC_CONF_SYSTEM"; else file="$RC_CONF_USER"; fi
  if [ -f "$file" ]; then cat "$file" > "$tmp"; fi
  awk -v k="$key" -v v="$key='$value'" 'BEGIN { d = 0 } index($0, k "=") == 1 { print v; d = 1; next } { print } END { if (!d) print v }' "$tmp" > "$tmp.new"
  if [ "$system" = "1" ]; then
    rc_sudo tee "$file" >/dev/null < "$tmp.new"
  else
    mkdir -p "$(dirname "$file")"
    cat "$tmp.new" > "$file"
  fi
  rm -f "$tmp" "$tmp.new"
  ok "$key = '$value'  ($file)"
}

rc_cmd_config() {
  local sub="${1:-list}" k v
  [ $# -gt 0 ] && shift
  case "$sub" in
    list)
      for k in $RC_CONFIG_KEYS; do
        v="${!k:-}"
        printf '  %-28s %s\n' "$k" "'$v'"
      done
      printf '\n  fichiers : %s (système), %s (utilisateur)\n' "$RC_CONF_SYSTEM" "$RC_CONF_USER"
      ;;
    get)
      [ $# -eq 1 ] || die "usage : raccourci config get <CLE>"
      rc_config_known "$1" || die "clé inconnue : $1"
      printf '%s\n' "${!1:-}"
      ;;
    set) rc_config_set "$@" ;;
    edit)
      local ed="${VISUAL:-${EDITOR:-nano}}"
      rc_has "$ed" || ed="vi"
      if [ "${1:-}" = "--system" ]; then
        rc_sudo "$ed" "$RC_CONF_SYSTEM"
      else
        mkdir -p "$(dirname "$RC_CONF_USER")"
        "$ed" "$RC_CONF_USER"
      fi
      ;;
    path) printf '%s\n%s\n' "$RC_CONF_SYSTEM" "$RC_CONF_USER" ;;
    *) die "sous-commande inconnue : $sub (list, get, set, edit, path)" ;;
  esac
}
