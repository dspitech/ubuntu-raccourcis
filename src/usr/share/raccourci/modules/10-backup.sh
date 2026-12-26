# shellcheck shell=bash
# 10-backup.sh : sauvegardes et synchronisation

_rc_bkdir() {
  printf '%s' "${RACCOURCI_BACKUP_DIR:-$HOME/backups}"
}

# @desc: Sauvegarde un dossier ou fichier en archive tar.gz horodatée
# @cat: backup
# @usage: bkp <chemin>
bkp() {
  local _src _base _dir _out
  _rc_need 'bkp <chemin>' "${1:-}" || return 1
  _src="${1%/}"
  if [ ! -e "$_src" ]; then _rc_err "introuvable : $_src"; return 1; fi
  _dir="$(_rc_bkdir)"
  mkdir -p -- "$_dir" || return 1
  _base="$(basename -- "$(readlink -f -- "$_src")")"
  _out="$_dir/${_base}_$(date +%Y%m%d-%H%M%S).tar.gz"
  # sudo dès qu'un seul élément est illisible (cas de /etc/shadow avec bketc).
  # L'archive est créée en 0600 : elle peut contenir des secrets.
  if [ -z "$(find "$_src" ! -type l ! -readable -print -quit 2>/dev/null)" ]; then
    (umask 077 && tar -czf "$_out" -C "$(dirname -- "$(readlink -f -- "$_src")")" "$_base") || return 1
  else
    (umask 077 && : > "$_out") || return 1
    _rc_sudo tar -czf "$_out" -C "$(dirname -- "$(readlink -f -- "$_src")")" "$_base" || return 1
    _rc_sudo chown "$(id -un):$(id -gn)" "$_out"
  fi
  if tar -tzf "$_out" >/dev/null 2>&1; then
    printf 'Sauvegarde créée et vérifiée : %s (%s)\n' "$_out" "$(du -h "$_out" | cut -f1)"
  else
    _rc_err "archive corrompue : $_out"
    return 1
  fi
}

# @desc: Sauvegarde la configuration système /etc
# @cat: backup
# @usage: bketc
bketc() {
  bkp /etc
}

# @desc: Liste les sauvegardes disponibles
# @cat: backup
# @usage: bkpls
bkpls() {
  ls -lht "$(_rc_bkdir)" 2>/dev/null || printf 'Aucune sauvegarde dans %s\n' "$(_rc_bkdir)"
}

# @desc: Restaure une archive dans un dossier de destination
# @cat: backup
# @usage: bkpr <archive> <destination>
bkpr() {
  if [ $# -lt 2 ]; then
    printf 'Usage : bkpr <archive> <destination>\n' >&2
    return 1
  fi
  [ -f "$1" ] || { _rc_err "archive introuvable : $1"; return 1; }
  mkdir -p -- "$2" || return 1
  _rc_confirm "Extraire $1 dans $2 (les fichiers existants seront écrasés) ?" || return 1
  _rc_sudo tar -xzf "$1" -C "$2"
}

# @desc: Ne garde que les N sauvegardes les plus récentes (7 par défaut)
# @cat: backup
# @usage: bkprot [nombre]
bkprot() {
  local _keep _dir _old _f
  _keep="${1:-${RACCOURCI_BACKUP_KEEP:-7}}"
  case "$_keep" in ''|*[!0-9]*) _rc_err 'le nombre doit être un entier'; return 1 ;; esac
  _dir="$(_rc_bkdir)"
  # shellcheck disable=SC2012
  _old="$(ls -1t "$_dir"/*.tar.gz 2>/dev/null | tail -n +$((_keep + 1)))"
  if [ -z "$_old" ]; then
    printf 'Rien à supprimer (moins de %s sauvegardes).\n' "$((_keep + 1))"
    return 0
  fi
  printf 'Sauvegardes à supprimer :\n%s\n' "$_old"
  _rc_confirm 'Confirmer la suppression ?' || return 1
  printf '%s\n' "$_old" | while IFS= read -r _f; do rm -f -- "$_f"; done
}

# @desc: Synchronise deux dossiers avec rsync (archive, progression)
# @cat: backup
# @usage: rs <source> <destination>
rs() {
  if [ $# -lt 2 ]; then
    printf 'Usage : rs <source> <destination>\n' >&2
    return 1
  fi
  _rc_tool rsync rsync || return 1
  rsync -aHh --info=progress2 "$@"
}
