# shellcheck shell=bash
# 04-network.sh : réseau, sécurité et SSH

# @desc: Affiche l'adresse IP publique
# @cat: network
# @usage: ippub
ippub() {
  local _u _ip
  _rc_tool curl curl || return 1
  for _u in https://api.ipify.org https://ifconfig.me/ip https://icanhazip.com; do
    _ip="$(curl -fsS --max-time 5 "$_u" 2>/dev/null)"
    if [ -n "$_ip" ]; then
      printf '%s\n' "$_ip"
      return 0
    fi
  done
  _rc_err "impossible de déterminer l'IP publique (pas de connexion ?)"
  return 1
}

# @desc: Affiche les adresses IP locales par interface
# @cat: network
# @usage: iploc
iploc() {
  ip -4 -o addr show scope global 2>/dev/null | awk '{print $2 ": " $4}'
}

# @desc: Ports ouverts et processus associés (ss -tulpn)
# @cat: network
# @usage: ports
ports() {
  _rc_sudo ss -tulpn
}

# @desc: Statut du pare-feu UFW avec numéros de règles
# @cat: network
# @usage: fw
fw() {
  _rc_tool ufw ufw || return 1
  _rc_sudo ufw status numbered
}

# @desc: Ouvre un port ou un service dans UFW
# @cat: network
# @usage: allow <port|port/proto|service>
allow() {
  _rc_need 'allow <port|port/proto|service>' "${1:-}" || return 1
  _rc_tool ufw ufw || return 1
  _rc_sudo ufw allow "$1"
}

# @desc: Bloque un port ou un service dans UFW
# @cat: network
# @usage: deny <port|port/proto|service>
deny() {
  _rc_need 'deny <port|port/proto|service>' "${1:-}" || return 1
  _rc_tool ufw ufw || return 1
  _rc_sudo ufw deny "$1"
}

# @desc: Supprime une règle UFW par son numéro (voir fw)
# @cat: network
# @usage: fwdel <numero>
fwdel() {
  case "${1:-}" in
    ''|*[!0-9]*) printf 'Usage : fwdel <numero>   (numéro affiché par fw)\n' >&2; return 1 ;;
  esac
  _rc_sudo ufw delete "$1"
}

# @desc: Active UFW en autorisant d'abord SSH pour éviter tout verrouillage
# @cat: network
# @usage: fwon
fwon() {
  local _ports _p
  _rc_tool ufw ufw || return 1
  _ports="$(_rc_sudo sshd -T 2>/dev/null | awk '$1 == "port" {print $2}')"
  _ports="${_ports:-22}"
  # Tous les ports SSH configurés sont autorisés ; en cas d'échec, UFW reste inactif
  while IFS= read -r _p; do
    printf 'Autorisation préalable du port SSH %s/tcp pour éviter tout verrouillage.\n' "$_p"
    _rc_sudo ufw allow "${_p}/tcp" || return 1
  done <<__RC_PORTS__
$_ports
__RC_PORTS__
  _rc_sudo ufw --force enable && _rc_sudo ufw status verbose
}

# @desc: Désactive UFW (confirmation)
# @cat: network
# @usage: fwoff
fwoff() {
  _rc_tool ufw ufw || return 1
  _rc_confirm 'Désactiver le pare-feu ?' || return 1
  _rc_sudo ufw disable
}

# @desc: IP bannies par Fail2Ban, jail par jail
# @cat: network
# @usage: banlist
banlist() {
  local _j
  if ! _rc_has fail2ban-client; then
    printf "Fail2Ban n'est pas installé. Installez-le avec : in fail2ban\n" >&2
    return 1
  fi
  _rc_sudo fail2ban-client status | sed -n 's/.*Jail list:[[:space:]]*//p' | tr -d ' ' | tr ',' '\n' | while IFS= read -r _j; do
    [ -n "$_j" ] || continue
    printf '== %s ==\n' "$_j"
    _rc_sudo fail2ban-client status "$_j" | sed -n 's/.*Banned IP list:[[:space:]]*/  /p'
  done
}

# @desc: Débannit une IP dans Fail2Ban
# @cat: network
# @usage: unban <ip>
unban() {
  _rc_need 'unban <ip>' "${1:-}" || return 1
  _rc_tool fail2ban-client fail2ban || return 1
  _rc_sudo fail2ban-client unban "$1"
}

# @desc: Génère un mot de passe fort aléatoire (24 caractères par défaut)
# @cat: network
# @usage: genpass [longueur]
genpass() {
  local _len="${1:-24}"
  case "$_len" in
    ''|*[!0-9]*) _rc_err 'la longueur doit être un entier'; return 1 ;;
  esac
  if [ "$_len" -lt 8 ] || [ "$_len" -gt 256 ]; then
    _rc_err 'longueur autorisée : 8 à 256'
    return 1
  fi
  head -c 16384 /dev/urandom | LC_ALL=C tr -dc 'A-Za-z0-9@#%^*_+=?!.,:-' | head -c "$_len"
  printf '\n'
}

# @desc: Affiche la clé publique SSH (propose d'en générer une si absente)
# @cat: network
# @usage: sshkey
sshkey() {
  local _k _found=""
  for _k in id_ed25519.pub id_ecdsa.pub id_rsa.pub; do
    if [ -f "$HOME/.ssh/$_k" ]; then _found="$HOME/.ssh/$_k"; break; fi
  done
  if [ -n "$_found" ]; then
    printf 'Clé publique (%s) :\n\n' "$_found"
    cat -- "$_found"
    return 0
  fi
  printf 'Aucune clé SSH dans %s/.ssh.\n' "$HOME"
  _rc_tool ssh-keygen openssh-client || return 1
  _rc_confirm 'Générer une clé ed25519 maintenant ?' || return 1
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh" \
    && ssh-keygen -t ed25519 -a 100 -C "$(id -un)@$(hostname)" -f "$HOME/.ssh/id_ed25519" \
    && printf '\nClé publique :\n\n' \
    && cat -- "$HOME/.ssh/id_ed25519.pub"
}

# @desc: Copie votre clé publique sur un serveur (ssh-copy-id)
# @cat: network
# @usage: sshcopy <utilisateur@hote>
sshcopy() {
  _rc_need 'sshcopy <utilisateur@hote>' "${1:-}" || return 1
  _rc_tool ssh-copy-id openssh-client || return 1
  ssh-copy-id "$@"
}

# @desc: Vérifie la configuration sshd et affiche les réglages sensibles
# @cat: network
# @usage: sshcheck
sshcheck() {
  _rc_tool sshd openssh-server || return 1
  _rc_sudo sshd -t && printf 'Configuration sshd valide.\n'
  _rc_sudo sshd -T 2>/dev/null | grep -E '^(port|permitrootlogin|passwordauthentication|pubkeyauthentication|maxauthtries|x11forwarding) '
}

# @desc: Teste la connectivité (passerelle, Internet, DNS, HTTPS)
# @cat: network
# @usage: nettest
nettest() {
  local _gw
  _gw="$(ip route 2>/dev/null | awk '/^default/ {print $3; exit}')"
  if [ -n "$_gw" ] && ping -c 1 -W 2 "$_gw" >/dev/null 2>&1; then printf '[OK] passerelle %s\n' "$_gw"; else printf '[KO] passerelle %s\n' "${_gw:-introuvable}"; fi
  if ping -c 1 -W 2 1.1.1.1 >/dev/null 2>&1; then printf '[OK] Internet (1.1.1.1)\n'; else printf '[KO] Internet (1.1.1.1)\n'; fi
  if getent hosts example.com >/dev/null 2>&1; then printf '[OK] résolution DNS\n'; else printf '[KO] résolution DNS\n'; fi
  if _rc_has curl && curl -fsS --max-time 5 -o /dev/null https://example.com 2>/dev/null; then printf '[OK] HTTPS\n'; else printf '[KO] HTTPS\n'; fi
  return 0
}

# @desc: Résout un nom de domaine (dig, sinon getent)
# @cat: network
# @usage: dnsq <domaine>
dnsq() {
  _rc_need 'dnsq <domaine>' "${1:-}" || return 1
  if _rc_has dig; then dig +short "$1"; else getent ahosts "$1" | awk '{print $1}' | sort -u; fi
}

# @desc: Mesure rapide du débit descendant
# @cat: network
# @usage: speed
speed() {
  _rc_tool curl curl || return 1
  curl -fsS -o /dev/null -w 'Débit descendant : %{speed_download} octets/s\n' --max-time 30 'https://speed.cloudflare.com/__down?bytes=25000000'
}
