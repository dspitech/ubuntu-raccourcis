# shellcheck shell=bash
# 11-logs.sh : journaux et diagnostic

# @desc: Journal système complet en direct
# @cat: logs
# @usage: jl
jl() {
  _rc_sudo journalctl -f
}

# @desc: Journal du jour
# @cat: logs
# @usage: jt
jt() {
  _rc_sudo journalctl --since today
}

# @desc: Taille occupée par le journal systemd
# @cat: logs
# @usage: jsz
jsz() {
  journalctl --disk-usage
}

# @desc: Réduit le journal systemd à une taille donnée (200M par défaut)
# @cat: logs
# @usage: jvac [taille]
jvac() {
  _rc_sudo journalctl --vacuum-size="${1:-200M}"
}

# Contenu des journaux d'authentification SSH
_rc_authlog() {
  if [ -r /var/log/auth.log ]; then
    cat /var/log/auth.log
  elif _rc_sudo test -r /var/log/auth.log 2>/dev/null; then
    _rc_sudo cat /var/log/auth.log
  else
    _rc_sudo journalctl -u ssh -u sshd --no-pager -o cat 2>/dev/null
  fi
}

# @desc: Dernières connexions SSH réussies et échouées
# @cat: logs
# @usage: auth
auth() {
  _rc_authlog | grep -E 'Accepted|Failed|Invalid user' | tail -n 30
}

# @desc: Top 10 des IP ayant échoué à se connecter en SSH
# @cat: logs
# @usage: sshf
sshf() {
  _rc_authlog | grep -E 'Failed password|Invalid user' | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | sort | uniq -c | sort -rn | head -n 10
}

# @desc: Fichier syslog en direct
# @cat: logs
# @usage: syslg
syslg() {
  _rc_sudo tail -n 50 -F /var/log/syslog
}

# @desc: Erreurs et avertissements du noyau (dmesg)
# @cat: logs
# @usage: dmg
dmg() {
  _rc_sudo dmesg -T --level=err,warn | tail -n 50
}

# @desc: Suit un fichier de log en direct (sudo si nécessaire)
# @cat: logs
# @usage: tl <fichier>
tl() {
  _rc_need 'tl <fichier>' "${1:-}" || return 1
  if [ -r "$1" ]; then tail -n 50 -F "$1"; else _rc_sudo tail -n 50 -F "$1"; fi
}

# @desc: Les 15 fichiers ou dossiers les plus lourds de /var/log
# @cat: logs
# @usage: logsz
logsz() {
  _rc_sudo du -ah /var/log 2>/dev/null | sort -rh | head -n 15
}
