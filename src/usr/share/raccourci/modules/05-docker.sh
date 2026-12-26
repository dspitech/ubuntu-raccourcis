# shellcheck shell=bash
# 05-docker.sh : conteneurs et DevOps

# Lance docker avec sudo si l'utilisateur n'est pas dans le groupe docker
_rc_docker() {
  if ! _rc_has docker; then
    _rc_err "docker est introuvable. Installez-le avec : in docker.io"
    return 1
  fi
  if [ "$(id -u)" -eq 0 ] || id -nG 2>/dev/null | tr ' ' '\n' | grep -qx docker; then
    command docker "$@"
  else
    _rc_sudo docker "$@"
  fi
}

# Docker Compose v2 (plugin) avec repli sur docker-compose v1
_rc_dc() {
  if _rc_docker compose version >/dev/null 2>&1; then
    _rc_docker compose "$@"
  elif _rc_has docker-compose; then
    _rc_sudo docker-compose "$@"
  else
    _rc_err "docker compose est introuvable. Installez-le avec : in docker-compose-v2"
    return 1
  fi
}

# @desc: Raccourci vers docker
# @cat: docker
# @usage: d <args>
d() {
  _rc_docker "$@"
}

# @desc: Raccourci vers docker compose
# @cat: docker
# @usage: dc <args>
dc() {
  _rc_dc "$@"
}

# @desc: Conteneurs en cours d'exécution
# @cat: docker
# @usage: dps
dps() {
  _rc_docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
}

# @desc: Tous les conteneurs, y compris arrêtés
# @cat: docker
# @usage: dpsa
dpsa() {
  _rc_docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
}

# @desc: Logs d'un conteneur en temps réel
# @cat: docker
# @usage: dlog <conteneur>
dlog() {
  _rc_need 'dlog <conteneur>' "${1:-}" || return 1
  _rc_docker logs -f --tail 100 "$1"
}

# @desc: Ouvre un shell interactif (bash ou sh) dans un conteneur
# @cat: docker
# @usage: dsh <conteneur>
dsh() {
  _rc_need 'dsh <conteneur>' "${1:-}" || return 1
  if _rc_docker exec "$1" sh -c 'command -v bash >/dev/null 2>&1'; then
    _rc_docker exec -it "$1" bash
  else
    _rc_docker exec -it "$1" sh
  fi
}

# @desc: docker compose up -d (démarre la pile du dossier courant)
# @cat: docker
# @usage: dup
dup() {
  _rc_dc up -d "$@"
}

# @desc: docker compose down (arrête et supprime la pile)
# @cat: docker
# @usage: ddown
ddown() {
  _rc_dc down "$@"
}

# @desc: docker compose restart
# @cat: docker
# @usage: dres
dres() {
  _rc_dc restart "$@"
}

# @desc: Logs de la pile compose en direct
# @cat: docker
# @usage: dcl [service]
dcl() {
  _rc_dc logs -f --tail 100 "$@"
}

# @desc: Liste les images Docker
# @cat: docker
# @usage: dimg
dimg() {
  _rc_docker images
}

# @desc: Consommation CPU et RAM des conteneurs (instantané)
# @cat: docker
# @usage: dstat
dstat() {
  _rc_docker stats --no-stream
}

# @desc: Arrête un conteneur, ou tous avec "all"
# @cat: docker
# @usage: dstop <conteneur|all>
dstop() {
  local _ids _id
  _rc_need 'dstop <conteneur|all>' "${1:-}" || return 1
  if [ "$1" = "all" ]; then
    _ids="$(_rc_docker ps -q)"
    [ -n "$_ids" ] || { printf 'Aucun conteneur en cours.\n'; return 0; }
    _rc_confirm 'Arrêter tous les conteneurs en cours ?' || return 1
    printf '%s\n' "$_ids" | while IFS= read -r _id; do _rc_docker stop "$_id"; done
  else
    _rc_docker stop "$1"
  fi
}

# @desc: Purge conteneurs arrêtés, réseaux et images inutilisées (--volumes en plus)
# @cat: docker
# @usage: dclean [--volumes]
dclean() {
  _rc_confirm 'Supprimer conteneurs arrêtés, réseaux et images inutilisées ?' || return 1
  _rc_docker container prune -f && _rc_docker network prune -f && _rc_docker image prune -a -f || return 1
  if [ "${1:-}" = "--volumes" ]; then
    _rc_confirm 'ATTENTION : supprimer aussi les volumes non utilisés (données perdues) ?' || return 1
    _rc_docker volume prune -f
  fi
  _rc_docker system df
}
