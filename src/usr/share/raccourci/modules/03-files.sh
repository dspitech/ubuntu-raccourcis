# shellcheck shell=bash
# 03-files.sh : navigation, droits et archives

# @desc: Remonte d'un dossier
# @cat: files
# @usage: ..
alias ..='cd ..'

# @desc: Remonte de deux dossiers
# @cat: files
# @usage: ...
alias ...='cd ../..'

# @desc: Remonte de trois dossiers
# @cat: files
# @usage: ....
alias ....='cd ../../..'

# @desc: Retourne au dossier précédent
# @cat: files
# @usage: -
alias -- -='cd -'

# @desc: Liste détaillée avec tailles lisibles
# @cat: files
# @usage: ll [chemin]
ll() {
  ls -lAFh --color=auto "$@"
}

# @desc: Liste tous les fichiers, y compris cachés
# @cat: files
# @usage: la [chemin]
la() {
  ls -A --color=auto "$@"
}

# @desc: Liste triée par date, du plus récent au plus ancien
# @cat: files
# @usage: lt [chemin]
lt() {
  ls -lAhtF --color=auto "$@"
}

# @desc: Arborescence sur 2 niveaux
# @cat: files
# @usage: tree [dossier]
tree() {
  if _rc_has tree; then
    command tree -L 2 "$@"
  else
    find "${1:-.}" -maxdepth 2 | LC_ALL=C sort | sed -e 's|[^/]*/|  |g'
  fi
}

# @desc: Crée un dossier (parents inclus) et s'y place
# @cat: files
# @usage: mkcd <dossier>
mkcd() {
  _rc_need 'mkcd <dossier>' "${1:-}" || return 1
  mkdir -p -- "$1" && cd -- "$1" || return 1
}

# @desc: Sauvegarde horodatée (fichier.bak_AAAAMMJJ-HHMMSS)
# @cat: files
# @usage: bak <fichier|dossier>
bak() {
  local _f _d
  _rc_need 'bak <fichier|dossier> [...]' "${1:-}" || return 1
  for _f in "$@"; do
    _f="${_f%/}"
    if [ ! -e "$_f" ]; then
      _rc_err "introuvable : $_f"
      continue
    fi
    _d="${_f}.bak_$(date +%Y%m%d-%H%M%S)"
    cp -a -- "$_f" "$_d" && printf '%s\n' "$_d"
  done
  return 0
}

# @desc: Extraction universelle (tar, gz, bz2, xz, zst, zip, 7z, rar, deb)
# @cat: files
# @usage: ex <archive> [dossier]
ex() {
  local _lc _dest _out
  _rc_need 'ex <archive> [dossier]' "${1:-}" || return 1
  if [ ! -f "$1" ]; then
    _rc_err "fichier introuvable : $1"
    return 1
  fi
  _dest="${2:-.}"
  mkdir -p -- "$_dest" || return 1
  _lc="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  _out="${_dest}/$(basename -- "$1")"
  _out="${_out%.*}"
  case "$_lc" in
    *.tar.gz|*.tgz)          tar -xzf "$1" -C "$_dest" ;;
    *.tar.bz2|*.tbz2|*.tbz)  tar -xjf "$1" -C "$_dest" ;;
    *.tar.xz|*.txz)          tar -xJf "$1" -C "$_dest" ;;
    *.tar.zst|*.tzst)        tar --zstd -xf "$1" -C "$_dest" ;;
    *.tar)                   tar -xf "$1" -C "$_dest" ;;
    *.gz)                    gunzip -c -- "$1" > "$_out" ;;
    *.bz2)                   bunzip2 -c -- "$1" > "$_out" ;;
    *.xz)                    xz -dc -- "$1" > "$_out" ;;
    *.zst)                   zstd -dc -- "$1" > "$_out" ;;
    *.z)                     uncompress -c -- "$1" > "$_out" ;;
    *.zip)                   _rc_tool unzip unzip && unzip -q -- "$1" -d "$_dest" ;;
    *.deb)                   dpkg-deb -x "$1" "$_dest" ;;
    *.7z)
      if _rc_has 7z; then 7z x -o"$_dest" -- "$1"
      elif _rc_has 7zz; then 7zz x -o"$_dest" -- "$1"
      elif _rc_has 7za; then 7za x -o"$_dest" -- "$1"
      else _rc_err "7z introuvable. Installez-le avec : in p7zip-full"; return 1
      fi ;;
    *.rar)
      if _rc_has unrar; then unrar x -o+ -- "$1" "$_dest/"
      elif _rc_has unar; then unar -o "$_dest" "$1"
      elif _rc_has bsdtar; then bsdtar -xf "$1" -C "$_dest"
      elif _rc_has 7z; then 7z x -o"$_dest" -- "$1"
      else _rc_err "aucun outil rar. Installez-en un avec : in unrar-free"; return 1
      fi ;;
    *) _rc_err "format non reconnu : $1"; return 1 ;;
  esac
}

# @desc: Change le propriétaire et le groupe, récursivement (chown -R user:user)
# @cat: files
# @usage: own <utilisateur> <chemin>
own() {
  if [ $# -lt 2 ]; then
    printf 'Usage : own <utilisateur> <chemin>\n' >&2
    return 1
  fi
  _rc_user_exists "$1" || { _rc_err "utilisateur inconnu : $1"; return 1; }
  if [ "$2" = "/" ]; then _rc_err 'refus de modifier la racine'; return 1; fi
  _rc_sudo chown -R "$1:$1" -- "$2"
}

# @desc: Prend la propriété d'un chemin pour l'utilisateur courant
# @cat: files
# @usage: mine <chemin>
mine() {
  _rc_need 'mine <chemin>' "${1:-}" || return 1
  if [ "$1" = "/" ]; then _rc_err 'refus de modifier la racine'; return 1; fi
  _rc_sudo chown -R "$(id -un):$(id -gn)" -- "$1"
}

# @desc: Change les droits en octal, récursivement (chmod -R)
# @cat: files
# @usage: perm <octal> <chemin>
perm() {
  if [ $# -lt 2 ]; then
    printf 'Usage : perm <code_octal> <chemin>   (ex : perm 755 /var/www)\n' >&2
    return 1
  fi
  case "$1" in
    [0-7][0-7][0-7]|[0-7][0-7][0-7][0-7]) ;;
    *) _rc_err "code octal invalide : $1"; return 1 ;;
  esac
  if [ "$2" = "/" ]; then _rc_err 'refus de modifier la racine'; return 1; fi
  _rc_sudo chmod -R "$1" -- "$2"
}

# @desc: Rend un fichier exécutable
# @cat: files
# @usage: cx <fichier>
cx() {
  _rc_need 'cx <fichier>' "${1:-}" || return 1
  chmod +x -- "$@"
}

# @desc: Recherche rapide de fichiers par nom (insensible à la casse)
# @cat: files
# @usage: ff <nom> [dossier]
ff() {
  _rc_need 'ff <nom> [dossier]' "${1:-}" || return 1
  find "${2:-.}" -iname "*$1*" -not -path '*/.git/*' 2>/dev/null
}

# @desc: Les 15 plus gros éléments du dossier courant
# @cat: files
# @usage: big
big() {
  find . -mindepth 1 -maxdepth 1 -print0 2>/dev/null | xargs -0 du -sh 2>/dev/null | sort -rh | head -n 15
}

# @desc: Les 15 plus gros fichiers de l'arborescence courante
# @cat: files
# @usage: bigf
bigf() {
  find "${1:-.}" -type f -printf '%s %p\n' 2>/dev/null | sort -rn | head -n 15 | awk '{ s = $1; $1 = ""; printf "%8.1f Mo %s\n", s / 1048576, $0 }'
}
