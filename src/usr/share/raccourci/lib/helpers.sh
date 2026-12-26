# shellcheck shell=bash
# helpers.sh : fonctions internes partagées par les modules (préfixe _rc_).
# Sourcé dans les shells interactifs (bash et zsh) : aucune option de shell modifiée.

_rc_has() { command -v "$1" >/dev/null 2>&1; }

_rc_err() { printf 'raccourci: %s\n' "$*" >&2; }

# _rc_need "usage" valeur : affiche l'usage si la valeur est vide
_rc_need() {
  if [ -z "${2:-}" ]; then
    printf 'Usage : %s\n' "$1" >&2
    return 1
  fi
  return 0
}

# _rc_tool commande paquet : vérifie qu'un outil est présent
_rc_tool() {
  if _rc_has "$1"; then
    return 0
  fi
  _rc_err "'$1' est introuvable. Installez-le avec : in $2"
  return 1
}

# Exécute une commande avec les droits root (sudo si nécessaire)
_rc_sudo() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif _rc_has sudo; then
    sudo "$@"
  else
    _rc_err 'sudo est requis pour cette action'
    return 1
  fi
}

# Demande une confirmation (RACCOURCI_ASSUME_YES=1 pour répondre oui d'office)
_rc_confirm() {
  local _ans
  if [ "${RACCOURCI_ASSUME_YES:-0}" = "1" ]; then
    return 0
  fi
  printf '%s [o/N] ' "$1" >&2
  read -r _ans || return 1
  case "$_ans" in
    o|O|y|Y|oui|Oui|OUI|yes|Yes|YES) return 0 ;;
    *) printf 'Annulé.\n' >&2; return 1 ;;
  esac
}

_rc_user_exists() { id -u "$1" >/dev/null 2>&1; }

# Barre de progression ASCII : _rc_bar <pourcentage>
_rc_bar() {
  awk -v p="${1:-0}" 'BEGIN { n = int(p * 20 / 100); if (n > 20) n = 20; s = "["; for (i = 0; i < 20; i++) s = s (i < n ? "#" : "."); print s "]" }'
}

# Utilisation CPU en pourcentage (échantillon de 0,3 s)
_rc_cpu_usage() {
  local _a1 _a2
  _a1="$(awk '/^cpu / {print $2+$3+$4+$5+$6+$7+$8, $5+$6}' /proc/stat)"
  sleep 0.3
  _a2="$(awk '/^cpu / {print $2+$3+$4+$5+$6+$7+$8, $5+$6}' /proc/stat)"
  printf '%s %s\n' "$_a1" "$_a2" | awk '{ dt = $3 - $1; di = $4 - $2; if (dt > 0) printf "%d", (100 * (dt - di)) / dt; else printf "0" }'
}

# Température(s) lue(s) dans /sys/class/thermal
_rc_temp() {
  local _out="" _f _v
  while IFS= read -r _f; do
    [ -r "$_f" ] || continue
    _v="$(awk '{printf "%.0f", $1 / 1000}' "$_f" 2>/dev/null)"
    if [ -n "$_v" ]; then _out="${_out:+$_out, }${_v} C"; fi
  done <<__RC_TEMP__
$(find /sys/class/thermal -maxdepth 2 -name temp -path '*thermal_zone*' 2>/dev/null | sort)
__RC_TEMP__
  if [ -n "$_out" ]; then
    printf '%s' "$_out"
  else
    printf 'non disponible (machine virtuelle ?)'
  fi
}
