#!/usr/bin/env bash
# uninstall.sh : désinstalle raccourci. Autonome : fonctionne même si le CLI est cassé.
#
#   curl -fsSL https://raw.githubusercontent.com/dspitech/ubuntu-raccourcis/main/uninstall.sh | sudo bash
#   curl -fsSL .../uninstall.sh | sudo bash -s -- --purge --all-users
#
# Options :
#   --purge       supprime aussi /etc/raccourci, les sauvegardes .pre-raccourci et le dépôt APT
#   --user-data   supprime les raccourcis personnalisés de l'utilisateur qui a lancé sudo
#   --all-users   supprime les données personnelles de tous les comptes
#   -y            sans confirmation (obligatoire quand le script est lu depuis un tube)
set -euo pipefail

PURGE=0
USERDATA=0
ALLUSERS=0
YES=0
for arg in "$@"; do
  case "$arg" in
    --purge) PURGE=1 ;;
    --user-data) USERDATA=1 ;;
    --all-users) ALLUSERS=1; USERDATA=1 ;;
    -y|--yes) YES=1 ;;
    -h|--help) sed -n '2,13p' "$0" 2>/dev/null | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Option inconnue : $arg" >&2; exit 1 ;;
  esac
done

[ "$(id -u)" -eq 0 ] || { echo "Erreur : droits root requis : relancez avec sudo" >&2; exit 1; }

if [ "$YES" = "0" ]; then
  if [ -r /dev/tty ]; then
    printf 'Désinstaller raccourci%s ? [o/N] ' "$([ "$PURGE" = "1" ] && printf ' (purge complète)')" > /dev/tty
    read -r ans < /dev/tty
    case "$ans" in o|O|y|Y|oui|OUI|yes|YES) ;; *) echo "Annulé."; exit 1 ;; esac
  else
    echo "Aucun terminal disponible : ajoutez -y pour confirmer." >&2
    exit 1
  fi
fi

remove_block() {
  local f="$1" t
  [ -f "$f" ] || return 0
  grep -qxF '# >>> raccourci >>>' "$f" || return 0
  t="$(mktemp)"
  awk -v b='# >>> raccourci >>>' -v e='# <<< raccourci <<<' '{ if ($0 == b) { skip = 1; blank = 0; next } if ($0 == e) { skip = 0; next } if (skip) next; if ($0 == "") { blank++; next } while (blank > 0) { print ""; blank-- } print } END { while (blank > 0) { print ""; blank-- } }' "$f" > "$t"
  cat "$t" > "$f"
  rm -f "$t"
}

# 1. Données personnelles
if [ "$ALLUSERS" = "1" ]; then
  getent passwd | cut -d: -f6 | sort -u | while IFS= read -r home; do
    [ -d "$home" ] && [ "$home" != "/" ] || continue
    rm -f "$home/.raccourci_custom" "$home/.raccourci_disable"
    rm -rf "$home/.config/raccourci"
  done
  echo "==> Données personnelles de tous les comptes supprimées"
elif [ "$USERDATA" = "1" ]; then
  target_home="$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)"
  if [ -n "$target_home" ] && [ "$target_home" != "/" ]; then
    rm -f "$target_home/.raccourci_custom"
    rm -rf "$target_home/.config/raccourci"
    echo "==> Données de ${SUDO_USER:-root} supprimées"
  fi
fi

# 2. Paquet Debian
export DEBIAN_FRONTEND=noninteractive
if dpkg-query -W -f='${db:Status-Abbrev}' raccourci 2>/dev/null | grep -q '^ii'; then
  if [ "$PURGE" = "1" ]; then
    echo "==> apt-get purge raccourci"
    apt-get purge -y raccourci
  else
    echo "==> apt-get remove raccourci"
    apt-get remove -y raccourci
  fi
fi

# 3. Reliquats (installations hors paquet, ou paquet déjà retiré) : idempotent
remove_block /etc/bash.bashrc
remove_block /etc/zsh/zshrc
rm -f /usr/bin/raccourci /usr/local/bin/raccourci \
      /etc/update-motd.d/99-raccourci /etc/bash_completion.d/raccourci \
      /etc/profile.d/raccourci.sh /usr/share/zsh/vendor-completions/_raccourci \
      /usr/share/man/man1/raccourci.1.gz
rm -rf /usr/share/raccourci /usr/share/doc/raccourci

if [ "$PURGE" = "1" ]; then
  rm -rf /etc/raccourci
  rm -f /etc/bash.bashrc.pre-raccourci /etc/zsh/zshrc.pre-raccourci
  rm -f /etc/apt/sources.list.d/raccourci.list /etc/apt/sources.list.d/raccourci.sources \
        /etc/apt/keyrings/raccourci.gpg /usr/share/keyrings/raccourci.gpg
  echo "==> Configuration et dépôt APT supprimés"
fi

echo "raccourci est désinstallé. Ouvrez un nouveau terminal pour retirer les raccourcis de votre session."
