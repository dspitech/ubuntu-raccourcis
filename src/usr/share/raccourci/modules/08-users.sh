# shellcheck shell=bash
# 08-users.sh : utilisateurs, groupes et sessions

# @desc: Liste les comptes utilisateurs humains (UID 1000 et plus) et root
# @cat: users
# @usage: uls
uls() {
  getent passwd | awk -F: '$3 == 0 || ($3 >= 1000 && $3 < 60000) { printf "%-18s uid=%-6s shell=%-18s home=%s\n", $1, $3, $7, $6 }'
}

# @desc: Crée un utilisateur (assistant adduser)
# @cat: users
# @usage: uadd <utilisateur>
uadd() {
  _rc_need 'uadd <utilisateur>' "${1:-}" || return 1
  _rc_sudo adduser "$1"
}

# @desc: Supprime un utilisateur (propose de supprimer aussi son dossier personnel)
# @cat: users
# @usage: udel <utilisateur>
udel() {
  _rc_need 'udel <utilisateur>' "${1:-}" || return 1
  _rc_user_exists "$1" || { _rc_err "utilisateur inconnu : $1"; return 1; }
  _rc_confirm "Supprimer l'utilisateur $1 ?" || return 1
  if _rc_confirm "Supprimer aussi son dossier personnel (irréversible) ?"; then
    _rc_sudo deluser --remove-home "$1"
  else
    _rc_sudo deluser "$1"
  fi
}

# @desc: Donne les droits sudo à un utilisateur
# @cat: users
# @usage: usudo <utilisateur>
usudo() {
  _rc_need 'usudo <utilisateur>' "${1:-}" || return 1
  _rc_user_exists "$1" || { _rc_err "utilisateur inconnu : $1"; return 1; }
  _rc_sudo usermod -aG sudo "$1"
}

# @desc: Retire les droits sudo à un utilisateur
# @cat: users
# @usage: unsudo <utilisateur>
unsudo() {
  _rc_need 'unsudo <utilisateur>' "${1:-}" || return 1
  _rc_user_exists "$1" || { _rc_err "utilisateur inconnu : $1"; return 1; }
  _rc_sudo gpasswd -d "$1" sudo
}

# @desc: Liste les membres du groupe sudo
# @cat: users
# @usage: uadmin
uadmin() {
  getent group sudo | awk -F: '{print $4}' | tr ',' '\n'
}

# @desc: Change le mot de passe d'un utilisateur (le vôtre par défaut)
# @cat: users
# @usage: upass [utilisateur]
upass() {
  if [ -n "${1:-}" ]; then _rc_sudo passwd "$1"; else passwd; fi
}

# @desc: Verrouille un compte (connexion par mot de passe impossible)
# @cat: users
# @usage: ulock <utilisateur>
ulock() {
  _rc_need 'ulock <utilisateur>' "${1:-}" || return 1
  _rc_user_exists "$1" || { _rc_err "utilisateur inconnu : $1"; return 1; }
  _rc_sudo passwd -l "$1"
}

# @desc: Déverrouille un compte
# @cat: users
# @usage: uunlock <utilisateur>
uunlock() {
  _rc_need 'uunlock <utilisateur>' "${1:-}" || return 1
  _rc_user_exists "$1" || { _rc_err "utilisateur inconnu : $1"; return 1; }
  _rc_sudo passwd -u "$1"
}

# @desc: Groupes et identifiants d'un utilisateur
# @cat: users
# @usage: ugrp [utilisateur]
ugrp() {
  id "${1:-$(id -un)}"
}

# @desc: Dernières connexions
# @cat: users
# @usage: ulast
ulast() {
  last -n 20
}

# @desc: Qui est connecté et que fait-il
# @cat: users
# @usage: uwho
uwho() {
  w
}

# @desc: Déconnecte tous les processus et sessions d'un utilisateur
# @cat: users
# @usage: ukick <utilisateur>
ukick() {
  _rc_need 'ukick <utilisateur>' "${1:-}" || return 1
  _rc_user_exists "$1" || { _rc_err "utilisateur inconnu : $1"; return 1; }
  _rc_confirm "Déconnecter $1 et terminer ses processus ?" || return 1
  _rc_sudo loginctl terminate-user "$1"
}
