# shellcheck shell=bash
# 07-web.sh : serveurs web et certificats

# @desc: Teste la configuration Nginx puis recharge si elle est valide
# @cat: web
# @usage: ngxtest
ngxtest() {
  _rc_tool nginx nginx || return 1
  _rc_sudo nginx -t && _rc_sudo systemctl reload nginx
}

# @desc: Journal d'erreurs Nginx en direct
# @cat: web
# @usage: ngxlog
ngxlog() {
  _rc_sudo tail -n 50 -F /var/log/nginx/error.log
}

# @desc: Journal d'accès Nginx en direct
# @cat: web
# @usage: ngxacc
ngxacc() {
  _rc_sudo tail -n 50 -F /var/log/nginx/access.log
}

# @desc: Liste les sites Nginx disponibles et activés
# @cat: web
# @usage: ngxls
ngxls() {
  # shellcheck disable=SC2012
  printf 'Disponibles :\n'
  ls -1 /etc/nginx/sites-available 2>/dev/null | sed 's/^/  /'
  printf 'Activés :\n'
  ls -1 /etc/nginx/sites-enabled 2>/dev/null | sed 's/^/  /'
  return 0
}

# @desc: Active un site Nginx puis teste et recharge
# @cat: web
# @usage: ngxon <site>
ngxon() {
  _rc_need 'ngxon <site>' "${1:-}" || return 1
  if [ ! -f "/etc/nginx/sites-available/$1" ]; then
    _rc_err "site introuvable : /etc/nginx/sites-available/$1"
    return 1
  fi
  _rc_sudo ln -sf "/etc/nginx/sites-available/$1" "/etc/nginx/sites-enabled/$1" && ngxtest
}

# @desc: Désactive un site Nginx puis teste et recharge
# @cat: web
# @usage: ngxoff <site>
ngxoff() {
  _rc_need 'ngxoff <site>' "${1:-}" || return 1
  if [ ! -e "/etc/nginx/sites-enabled/$1" ]; then
    _rc_err "site non activé : $1"
    return 1
  fi
  _rc_sudo rm -- "/etc/nginx/sites-enabled/$1" && ngxtest
}

# @desc: Renouvelle les certificats Let's Encrypt (certbot renew)
# @cat: web
# @usage: sslrenew
sslrenew() {
  _rc_tool certbot certbot || return 1
  _rc_sudo certbot renew
}

# @desc: Liste les certificats gérés par certbot et leur expiration
# @cat: web
# @usage: sslls
sslls() {
  _rc_tool certbot certbot || return 1
  _rc_sudo certbot certificates
}

# @desc: Obtient un certificat Nginx pour un domaine (certbot --nginx)
# @cat: web
# @usage: sslnew <domaine>
sslnew() {
  _rc_need 'sslnew <domaine>' "${1:-}" || return 1
  _rc_tool certbot certbot || return 1
  _rc_sudo certbot --nginx -d "$1"
}

# @desc: Affiche l'émetteur et les dates du certificat HTTPS d'un domaine
# @cat: web
# @usage: sslchk <domaine>
sslchk() {
  _rc_need 'sslchk <domaine>' "${1:-}" || return 1
  _rc_tool openssl openssl || return 1
  printf '' | openssl s_client -servername "$1" -connect "$1:443" 2>/dev/null | openssl x509 -noout -subject -issuer -dates
}

# @desc: En-têtes HTTP d'une URL (curl -I, redirections suivies)
# @cat: web
# @usage: hdr <url>
hdr() {
  _rc_need 'hdr <url>' "${1:-}" || return 1
  _rc_tool curl curl || return 1
  curl -sSIL --max-time 15 "$1"
}
