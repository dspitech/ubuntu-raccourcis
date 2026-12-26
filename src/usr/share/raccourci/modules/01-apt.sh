# shellcheck shell=bash
# 01-apt.sh : gestion des paquets (APT)
# Convention : chaque raccourci est précédé de @desc, @cat et (optionnel) @usage.

# Liste les versions de noyau installées, hors noyau actif et noyau le plus récent
_rc_old_kernels() {
  local _running _newest _v
  _running="$(uname -r)"
  _newest="$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'linux-image-[0-9]*' 2>/dev/null | awk '$1 == "ii" {print $2}' | sed 's/^linux-image-//' | sort -V | tail -n 1)"
  dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'linux-image-[0-9]*' 2>/dev/null | awk '$1 == "ii" {print $2}' | sed 's/^linux-image-//' | sort -V | while IFS= read -r _v; do
    if [ "$_v" != "$_running" ] && [ "$_v" != "$_newest" ]; then
      printf '%s\n' "$_v"
    fi
  done
}

# Lit des noms de paquets (un par ligne) sur l'entrée standard et les purge
_rc_purge_stdin() {
  local _line
  set --
  while IFS= read -r _line; do
    if [ -n "$_line" ]; then set -- "$@" "$_line"; fi
  done
  [ "$#" -gt 0 ] || return 0
  _rc_sudo apt-get purge -y "$@"
}

# @desc: Mise à jour complète (update, full-upgrade, autoremove, autoclean)
# @cat: apt
# @usage: up
up() {
  _rc_sudo apt-get update \
    && _rc_sudo apt-get full-upgrade -y \
    && _rc_sudo apt-get autoremove --purge -y \
    && _rc_sudo apt-get autoclean \
    || return 1
  if [ -f /var/run/reboot-required ]; then
    printf '\nUn redémarrage est nécessaire pour finaliser la mise à jour (raccourci : reb).\n'
  fi
  return 0
}

# Fonction réelle derrière l'alias "in" (le mot "in" est réservé en bash)
_rc_in() {
  _rc_need 'in <paquet> [paquet...]' "${1:-}" || return 1
  _rc_sudo apt-get install -y "$@"
}

# @desc: Installe un ou plusieurs paquets
# @cat: apt
# @usage: in <paquet> [paquet...]
alias in='_rc_in'

# @desc: Supprime un paquet avec sa configuration puis nettoie les orphelins
# @cat: apt
# @usage: un <paquet> [paquet...]
un() {
  _rc_need 'un <paquet> [paquet...]' "${1:-}" || return 1
  _rc_sudo apt-get remove --purge -y "$@" && _rc_sudo apt-get autoremove --purge -y
}

# @desc: Recherche un paquet dans les dépôts
# @cat: apt
# @usage: s <mot>
s() {
  _rc_need 's <mot>' "${1:-}" || return 1
  apt search "$@" 2>/dev/null
}

# @desc: Affiche les détails d'un paquet (sinon ouvre le manuel info GNU)
# @cat: apt
# @usage: info <paquet>
info() {
  _rc_need 'info <paquet>' "${1:-}" || return 1
  if apt-cache show "$1" >/dev/null 2>&1; then
    apt show "$1" 2>/dev/null
  elif _rc_has info; then
    command info "$@"
  else
    _rc_err "paquet introuvable : $1"
    return 1
  fi
}

# @desc: Nettoyage complet : cache apt, orphelins, configs résiduelles, anciens noyaux
# @cat: apt
# @usage: clean
clean() {
  local _old _v
  printf 'Nettoyage du cache APT et des paquets orphelins...\n'
  _rc_sudo apt-get clean || return 1
  _rc_sudo apt-get autoremove --purge -y || return 1
  dpkg -l 2>/dev/null | awk '/^rc/ {print $2}' | _rc_purge_stdin
  _old="$(_rc_old_kernels)"
  if [ -n "$_old" ]; then
    printf 'Anciens noyaux détectés (noyau actif et plus récent conservés) :\n%s\n' "$_old"
    if _rc_confirm 'Les supprimer ?'; then
      printf '%s\n' "$_old" | while IFS= read -r _v; do
        dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' "linux-*-${_v}" 2>/dev/null | awk '$1 == "ii" {print $2}'
      done | _rc_purge_stdin
      _rc_sudo apt-get autoremove --purge -y
    fi
  else
    printf 'Aucun ancien noyau à supprimer.\n'
  fi
  return 0
}

# @desc: Liste les paquets pouvant être mis à jour
# @cat: apt
# @usage: outd
outd() {
  apt list --upgradable 2>/dev/null
}

# @desc: Bloque la mise à jour d'un paquet (apt-mark hold)
# @cat: apt
# @usage: pin <paquet>
pin() {
  _rc_need 'pin <paquet> [paquet...]' "${1:-}" || return 1
  _rc_sudo apt-mark hold "$@"
}

# @desc: Débloque la mise à jour d'un paquet
# @cat: apt
# @usage: unpin <paquet>
unpin() {
  _rc_need 'unpin <paquet> [paquet...]' "${1:-}" || return 1
  _rc_sudo apt-mark unhold "$@"
}

# @desc: Indique quel paquet fournit un fichier ou une commande
# @cat: apt
# @usage: pkgof <fichier|commande>
pkgof() {
  local _t
  _rc_need 'pkgof <fichier|commande>' "${1:-}" || return 1
  _t="$(command -v "$1" 2>/dev/null || printf '%s' "$1")"
  dpkg -S "$(readlink -f "$_t")" 2>/dev/null || dpkg -S "$_t"
}

# @desc: Liste les fichiers installés par un paquet
# @cat: apt
# @usage: pkgls <paquet>
pkgls() {
  _rc_need 'pkgls <paquet>' "${1:-}" || return 1
  dpkg -L "$1"
}

# @desc: Liste les paquets installés manuellement
# @cat: apt
# @usage: inst
inst() {
  apt-mark showmanual | sort
}

# @desc: Répare un système APT cassé (dpkg --configure, install -f)
# @cat: apt
# @usage: aptfx
aptfx() {
  _rc_sudo dpkg --configure -a && _rc_sudo apt-get install -f -y
}
