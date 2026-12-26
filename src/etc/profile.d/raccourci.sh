# shellcheck shell=sh
# Filet de sécurité : charge raccourci dans les shells de connexion bash,
# même si le bloc de /etc/bash.bashrc a été écrasé par une mise à jour de bash.
if [ -n "${BASH_VERSION:-}" ] && [ -r /usr/share/raccourci/raccourci.sh ]; then
  . /usr/share/raccourci/raccourci.sh
fi
