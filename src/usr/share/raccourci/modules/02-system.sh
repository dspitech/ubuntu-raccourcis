# shellcheck shell=bash
# 02-system.sh : administration, services et matériel

# @desc: Tableau de bord complet (OS, noyau, uptime, CPU, RAM, disque, température)
# @cat: system
# @usage: sys
sys() {
  local _os _cpu _cores _usage _mp _dp _ip
  _os="$(. /etc/os-release 2>/dev/null; printf '%s' "${PRETTY_NAME:-$(uname -s)}")"
  _cpu="$(awk -F': ' '/model name/ {print $2; exit}' /proc/cpuinfo 2>/dev/null)"
  _cores="$(nproc 2>/dev/null)"
  _usage="$(_rc_cpu_usage)"
  _mp="$(free | awk '/^Mem:/ {printf "%d", $3 * 100 / $2}')"
  _dp="$(df -P / | awk 'NR == 2 {gsub("%", "", $5); print $5}')"
  _ip="$(hostname -I 2>/dev/null | awk '{print $1}')"
  printf '\nTableau de bord : %s\n\n' "$(hostname)"
  printf '  %-12s %s\n' 'OS' "$_os"
  printf '  %-12s %s\n' 'Noyau' "$(uname -r)"
  printf '  %-12s %s\n' 'Uptime' "$(uptime -p 2>/dev/null | sed 's/^up //')"
  printf '  %-12s %s\n' 'IP' "${_ip:-inconnue}"
  printf '  %-12s %s (%s coeurs)\n' 'CPU' "${_cpu:-inconnu}" "${_cores:-?}"
  printf '  %-12s %s %s%%   charge : %s\n' 'Usage CPU' "$(_rc_bar "$_usage")" "$_usage" "$(cut -d' ' -f1-3 /proc/loadavg)"
  printf '  %-12s %s %s%%   %s\n' 'RAM' "$(_rc_bar "$_mp")" "$_mp" "$(free -h | awk '/^Mem:/ {print $3 " / " $2}')"
  printf '  %-12s %s\n' 'Swap' "$(free -h | awk '/^Swap:/ {print $3 " / " $2}')"
  printf '  %-12s %s %s%%   %s\n' 'Disque /' "$(_rc_bar "$_dp")" "$_dp" "$(df -h / | awk 'NR == 2 {print $3 " / " $2}')"
  printf '  %-12s %s\n' 'Température' "$(_rc_temp)"
  printf '\n'
}

# @desc: Éteint la machine (confirmation, -y pour l'ignorer)
# @cat: system
# @usage: off [-y]
off() {
  local _n
  if [ "${1:-}" != "-y" ]; then
    _n="$(who 2>/dev/null | wc -l | tr -d ' ')"
    if [ "${_n:-0}" -gt 1 ]; then printf '%s sessions sont ouvertes sur cette machine.\n' "$_n" >&2; fi
    _rc_confirm 'Éteindre la machine maintenant ?' || return 1
  fi
  sync
  _rc_sudo systemctl poweroff
}

# @desc: Redémarre la machine (confirmation, -y pour l'ignorer)
# @cat: system
# @usage: reb [-y]
reb() {
  local _n
  if [ "${1:-}" != "-y" ]; then
    _n="$(who 2>/dev/null | wc -l | tr -d ' ')"
    if [ "${_n:-0}" -gt 1 ]; then printf '%s sessions sont ouvertes sur cette machine.\n' "$_n" >&2; fi
    _rc_confirm 'Redémarrer la machine maintenant ?' || return 1
  fi
  sync
  _rc_sudo systemctl reboot
}

# @desc: Statut d'un service (systemctl status)
# @cat: system
# @usage: st <service>
st() {
  _rc_need 'st <service>' "${1:-}" || return 1
  systemctl status "$1" --no-pager -l
}

# @desc: Démarre un service
# @cat: system
# @usage: sta <service>
sta() {
  _rc_need 'sta <service>' "${1:-}" || return 1
  _rc_sudo systemctl start "$1" && systemctl status "$1" --no-pager -n 5
}

# @desc: Arrête un service
# @cat: system
# @usage: sto <service>
sto() {
  _rc_need 'sto <service>' "${1:-}" || return 1
  _rc_sudo systemctl stop "$1" && systemctl status "$1" --no-pager -n 5
}

# @desc: Redémarre un service
# @cat: system
# @usage: res <service>
res() {
  _rc_need 'res <service>' "${1:-}" || return 1
  _rc_sudo systemctl restart "$1" && systemctl status "$1" --no-pager -n 5
}

# @desc: Active un service au démarrage et le lance (enable --now)
# @cat: system
# @usage: ena <service>
ena() {
  _rc_need 'ena <service>' "${1:-}" || return 1
  _rc_sudo systemctl enable --now "$1"
}

# @desc: Désactive un service au démarrage et l'arrête (disable --now)
# @cat: system
# @usage: dis <service>
dis() {
  _rc_need 'dis <service>' "${1:-}" || return 1
  _rc_sudo systemctl disable --now "$1"
}

# @desc: Journal d'un service en direct (50 dernières lignes puis suivi)
# @cat: system
# @usage: logs <service>
logs() {
  _rc_need 'logs <service>' "${1:-}" || return 1
  _rc_sudo journalctl -u "$1" -f -n 50
}

# @desc: Erreurs système récentes du démarrage courant (journalctl -p 3 -xb)
# @cat: system
# @usage: err
err() {
  _rc_sudo journalctl -p 3 -xb
}

# @desc: Liste les services en cours d'exécution
# @cat: system
# @usage: svc
svc() {
  systemctl list-units --type=service --state=running --no-pager
}

# @desc: Liste les services en échec
# @cat: system
# @usage: fail
fail() {
  systemctl --failed --no-pager
}

# @desc: Liste les tâches planifiées (timers systemd)
# @cat: system
# @usage: tmr
tmr() {
  systemctl list-timers --no-pager
}

# @desc: Top 10 des processus les plus gourmands en CPU
# @cat: system
# @usage: topcpu
topcpu() {
  ps -eo pid,user,%cpu,%mem,etime,comm --sort=-%cpu | head -n 11
}

# @desc: Top 10 des processus les plus gourmands en RAM
# @cat: system
# @usage: topmem
topmem() {
  ps -eo pid,user,%cpu,%mem,etime,comm --sort=-%mem | head -n 11
}

# @desc: Arrête proprement un processus par son nom (SIGTERM puis SIGKILL sur demande)
# @cat: system
# @usage: killp <nom>
killp() {
  local _i=0
  _rc_need 'killp <nom>' "${1:-}" || return 1
  if ! pgrep -x -- "$1" >/dev/null 2>&1; then
    _rc_err "aucun processus nommé '$1'"
    return 1
  fi
  printf 'Processus trouvés :\n'
  pgrep -a -x -- "$1"
  _rc_sudo pkill -TERM -x -- "$1"
  while [ "$_i" -lt 5 ] && pgrep -x -- "$1" >/dev/null 2>&1; do
    sleep 1
    _i=$((_i + 1))
  done
  if pgrep -x -- "$1" >/dev/null 2>&1; then
    printf 'Le processus résiste à SIGTERM.\n'
    if _rc_confirm 'Forcer avec SIGKILL ?'; then
      _rc_sudo pkill -KILL -x -- "$1"
    fi
  else
    printf 'Processus arrêté proprement.\n'
  fi
  return 0
}

# @desc: Mémoire et swap en clair
# @cat: system
# @usage: mem
mem() {
  free -h
}

# @desc: Informations détaillées sur le processeur
# @cat: system
# @usage: cpu
cpu() {
  lscpu
}

# @desc: Affiche ou change le fuseau horaire
# @cat: system
# @usage: tz [fuseau]
tz() {
  if [ -z "${1:-}" ]; then
    timedatectl
  else
    _rc_sudo timedatectl set-timezone "$1"
  fi
}
