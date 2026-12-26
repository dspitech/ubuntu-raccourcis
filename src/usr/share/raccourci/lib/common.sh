# shellcheck shell=bash
# common.sh : constantes, couleurs et fonctions utilitaires du CLI raccourci.

RC_VERSION="$(tr -d '[:space:]' < "${RACCOURCI_HOME}/VERSION" 2>/dev/null || true)"
RC_VERSION="${RC_VERSION:-inconnue}"
RC_MODULES_DIR="${RACCOURCI_HOME}/modules"
RC_LIB_DIR="${RACCOURCI_HOME}/lib"
RC_CONF_SYSTEM="/etc/raccourci/raccourci.conf"
RC_CONF_USER="${XDG_CONFIG_HOME:-${HOME:-/root}/.config}/raccourci/raccourci.conf"
RC_CUSTOM_USER="${HOME:-/root}/.raccourci_custom"
RC_CUSTOM_GLOBAL="/etc/raccourci/custom.sh"
RC_CATEGORIES="apt system files network docker git web users disk backup logs tools custom"
RC_ASSUME_YES=0

rc_load_config() {
  if [ -r "$RC_CONF_SYSTEM" ]; then
    # shellcheck source=/dev/null
    . "$RC_CONF_SYSTEM"
  fi
  if [ -r "$RC_CONF_USER" ]; then
    # shellcheck source=/dev/null
    . "$RC_CONF_USER"
  fi
  : "${RACCOURCI_GITHUB_REPO:=dspitech/ubuntu-raccourcis}"
  : "${RACCOURCI_COLOR:=auto}"
  : "${RACCOURCI_DISABLED_MODULES:=}"
  : "${RACCOURCI_MOTD:=1}"
  : "${RACCOURCI_MOTD_SERVICES:=ssh ufw fail2ban nginx docker cron}"
  : "${RACCOURCI_MOTD_SHORTCUTS:=up sys ports dps err}"
  : "${RACCOURCI_BACKUP_DIR:=}"
  : "${RACCOURCI_BACKUP_KEEP:=7}"
  return 0
}

rc_colors() {
  if [ "$RACCOURCI_COLOR" = "always" ] || { [ "$RACCOURCI_COLOR" = "auto" ] && [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; }; then
    C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
    C_RED=$'\033[31m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'
    C_BLUE=$'\033[34m'; C_MAGENTA=$'\033[35m'; C_CYAN=$'\033[36m'
  else
    C_RESET=""; C_BOLD=""; C_DIM=""; C_RED=""; C_GREEN=""
    C_YELLOW=""; C_BLUE=""; C_MAGENTA=""; C_CYAN=""
  fi
  return 0
}

say()  { printf '%s\n' "$*"; }
info() { printf '%s[..]%s %s\n' "$C_CYAN" "$C_RESET" "$*"; }
ok()   { printf '%s[OK]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '%s[!!]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()  { printf '%s[KO]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()  { err "$*"; exit 1; }

rc_has() { command -v "$1" >/dev/null 2>&1; }

rc_sudo() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif rc_has sudo; then
    sudo "$@"
  else
    die "sudo est requis pour cette action"
  fi
}

rc_confirm() {
  local ans
  if [ "$RC_ASSUME_YES" = "1" ]; then
    return 0
  fi
  printf '%s [o/N] ' "$1" >&2
  read -r ans || return 1
  case "$ans" in
    o|O|y|Y|oui|Oui|OUI|yes|Yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

rc_need_cmd() {
  rc_has "$1" || die "commande requise introuvable : $1 (installez-la avec : sudo apt install ${2:-$1})"
}

rc_is_dpkg_installed() {
  dpkg-query -W -f='${db:Status-Abbrev}' raccourci 2>/dev/null | grep -q '^ii'
}
