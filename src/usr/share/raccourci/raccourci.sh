# shellcheck shell=bash
# raccourci.sh : chargeur des raccourcis pour les shells interactifs (bash et zsh).
# Sourcé depuis /etc/bash.bashrc, /etc/zsh/zshrc et /etc/profile.d/raccourci.sh.
# Ne jamais activer "set -e" ici : ce fichier vit dans le shell de l'utilisateur.

# Uniquement bash ou zsh
if [ -z "${BASH_VERSION:-}${ZSH_VERSION:-}" ]; then
  return 0
fi

# Uniquement en mode interactif, sauf si RACCOURCI_FORCE=1 (utilisé par "raccourci run")
case "$-" in
  *i*) ;;
  *) if [ "${RACCOURCI_FORCE:-0}" != "1" ]; then return 0; fi ;;
esac

# Désactivation globale ou par utilisateur
if [ -n "${RACCOURCI_DISABLE:-}" ] || [ -e "${HOME:-/nonexistent}/.raccourci_disable" ]; then
  return 0
fi

# Éviter un double chargement (variable volontairement non exportée)
if [ -n "${__RACCOURCI_LOADED:-}" ]; then
  return 0
fi
__RACCOURCI_LOADED=1

RACCOURCI_HOME="${RACCOURCI_HOME:-/usr/share/raccourci}"
[ -d "$RACCOURCI_HOME/modules" ] || return 0

# Configuration (système puis utilisateur)
if [ -r /etc/raccourci/raccourci.conf ]; then . /etc/raccourci/raccourci.conf; fi
if [ -r "${XDG_CONFIG_HOME:-${HOME:-/nonexistent}/.config}/raccourci/raccourci.conf" ]; then
  . "${XDG_CONFIG_HOME:-${HOME:-/nonexistent}/.config}/raccourci/raccourci.conf"
fi

. "$RACCOURCI_HOME/lib/helpers.sh"

for __rc_f in "$RACCOURCI_HOME"/modules/*.sh; do
  [ -r "$__rc_f" ] || continue
  __rc_n="${__rc_f##*/}"
  __rc_n="${__rc_n%.sh}"
  __rc_s="${__rc_n#*-}"
  case " ${RACCOURCI_DISABLED_MODULES:-} " in
    *" $__rc_n "*|*" $__rc_s "*) continue ;;
  esac
  . "$__rc_f"
done
unset __rc_f __rc_n __rc_s

# Raccourcis globaux puis personnels
if [ -r /etc/raccourci/custom.sh ]; then . /etc/raccourci/custom.sh; fi
if [ -r "${HOME:-/nonexistent}/.raccourci_custom" ]; then . "${HOME}/.raccourci_custom"; fi

return 0
