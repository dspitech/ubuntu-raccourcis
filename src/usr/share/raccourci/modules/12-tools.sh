# shellcheck shell=bash
# 12-tools.sh : outils divers

# @desc: Recherche interactive des raccourcis (fzf ou menu natif) et exécution
# @cat: tools
# @usage: r [mot-clé]
r() {
  local _line
  if ! _rc_has raccourci; then
    _rc_err 'la commande raccourci est introuvable'
    return 1
  fi
  _line="$(raccourci ui --print "$@")" || return $?
  [ -n "$_line" ] || return 0
  if [ -n "${BASH_VERSION:-}" ]; then
    history -s "$_line"
  elif [ -n "${ZSH_VERSION:-}" ]; then
    print -s -- "$_line"
  fi
  eval "$_line"
}

# @desc: Recharge le shell (reprend la configuration et les raccourcis)
# @cat: tools
# @usage: rl
rl() {
  exec "${SHELL:-/bin/bash}" -l
}

# @desc: Recherche dans l'historique des commandes
# @cat: tools
# @usage: h <mot>
h() {
  _rc_need 'h <mot>' "${1:-}" || return 1
  if [ -n "${ZSH_VERSION:-}" ]; then fc -l 1; else history; fi | grep -i -- "$1" | tail -n 30
}

# @desc: Affiche le PATH, une entrée par ligne
# @cat: tools
# @usage: paths
paths() {
  printf '%s\n' "$PATH" | tr ':' '\n'
}

# @desc: Date et heure en plusieurs formats
# @cat: tools
# @usage: now
now() {
  date '+Local : %Y-%m-%d %H:%M:%S %Z'
  date -u '+UTC   : %Y-%m-%d %H:%M:%S'
  date '+Epoch : %s'
}

# @desc: Calculatrice (+ - * / % ^ et parenthèses)
# @cat: tools
# @usage: calc <expression>
calc() {
  _rc_need 'calc <expression>   (ex : calc "2*(3+4)")' "${1:-}" || return 1
  case "$*" in
    *[!0-9+*/.%^\ \(\)-]*) _rc_err 'caractères non autorisés'; return 1 ;;
  esac
  awk "BEGIN { print $* }"
}

# @desc: Serveur web local du dossier courant (8000 par défaut)
# @cat: tools
# @usage: serve [port]
serve() {
  _rc_tool python3 python3 || return 1
  python3 -m http.server "${1:-8000}"
}

# @desc: Météo d'une ville (service wttr.in)
# @cat: tools
# @usage: wx [ville]
wx() {
  _rc_tool curl curl || return 1
  curl -fsS --max-time 10 "https://wttr.in/${1:-}?format=3"
}

# @desc: Empreinte SHA-256 d'un fichier
# @cat: tools
# @usage: sha <fichier>
sha() {
  _rc_need 'sha <fichier>' "${1:-}" || return 1
  sha256sum -- "$@"
}

# @desc: Ajoute une note horodatée dans ~/.notes
# @cat: tools
# @usage: note <texte>
note() {
  _rc_need 'note <texte>' "${1:-}" || return 1
  printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M')" "$*" >> "$HOME/.notes" && printf 'Note enregistrée.\n'
}

# @desc: Affiche les notes enregistrées
# @cat: tools
# @usage: notes
notes() {
  if [ -f "$HOME/.notes" ]; then cat "$HOME/.notes"; else printf 'Aucune note.\n'; fi
}

# @desc: Efface l'écran
# @cat: tools
# @usage: cls
cls() {
  clear
}

# @desc: Affiche un raccourci au hasard pour apprendre
# @cat: tools
# @usage: tip
tip() {
  raccourci tip
}
