#!/bin/sh
# cleanup.sh : retire de façon idempotente tout ce que raccourci a posé sur le système.
# Réservé à root. Options :
#   --system          retire les fichiers système et le bloc des fichiers rc
#   --purge           retire aussi /etc/raccourci, les sauvegardes .pre-raccourci et le dépôt APT
#   --all-users-data  supprime ~/.raccourci_custom et ~/.config/raccourci de tous les comptes
set -eu

SYSTEM=0
PURGE=0
ALLDATA=0
for arg in "$@"; do
  case "$arg" in
    --system) SYSTEM=1 ;;
    --purge) PURGE=1 ;;
    --all-users-data) ALLDATA=1 ;;
    *) echo "cleanup.sh : option inconnue : $arg" >&2; exit 2 ;;
  esac
done

if [ "$(id -u)" -ne 0 ]; then
  echo "cleanup.sh : les droits root sont requis" >&2
  exit 1
fi

remove_block() {
  f="$1"
  [ -f "$f" ] || return 0
  grep -qxF '# >>> raccourci >>>' "$f" || return 0
  t="$(mktemp)"
  awk -v b='# >>> raccourci >>>' -v e='# <<< raccourci <<<' '{ if ($0 == b) { skip = 1; blank = 0; next } if ($0 == e) { skip = 0; next } if (skip) next; if ($0 == "") { blank++; next } while (blank > 0) { print ""; blank-- } print } END { while (blank > 0) { print ""; blank-- } }' "$f" > "$t"
  cat "$t" > "$f"
  rm -f "$t"
}

if [ "$ALLDATA" = "1" ]; then
  getent passwd | cut -d: -f6 | sort -u | while IFS= read -r home; do
    if [ ! -d "$home" ] || [ "$home" = "/" ]; then continue; fi
    rm -f "$home/.raccourci_custom" "$home/.raccourci_disable"
    rm -rf "$home/.config/raccourci"
  done
fi

if [ "$SYSTEM" = "1" ]; then
  remove_block /etc/bash.bashrc
  remove_block /etc/zsh/zshrc
  rm -f /usr/bin/raccourci /usr/local/bin/raccourci \
        /etc/update-motd.d/99-raccourci /etc/bash_completion.d/raccourci \
        /etc/profile.d/raccourci.sh /usr/share/zsh/vendor-completions/_raccourci \
        /usr/share/man/man1/raccourci.1.gz
  rm -rf /usr/share/raccourci /usr/share/doc/raccourci
fi

if [ "$PURGE" = "1" ]; then
  rm -rf /etc/raccourci
  rm -f /etc/bash.bashrc.pre-raccourci /etc/zsh/zshrc.pre-raccourci
  rm -f /etc/apt/sources.list.d/raccourci.list /etc/apt/sources.list.d/raccourci.sources \
        /etc/apt/keyrings/raccourci.gpg /usr/share/keyrings/raccourci.gpg
fi
exit 0
