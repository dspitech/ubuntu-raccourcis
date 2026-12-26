# shellcheck shell=sh
# integrate.sh : applique ou retire le bloc de chargement de raccourci dans les
# fichiers rc globaux (bash et zsh). Compatible POSIX sh. Idempotent.
# Utilisé par postinst, prerm, "raccourci repair" et les scripts d'installation.

RC_BLOCK_BEGIN='# >>> raccourci >>>'
RC_BLOCK_END='# <<< raccourci <<<'
RC_LOADER='/usr/share/raccourci/raccourci.sh'

rc_block_present() {
  [ -f "$1" ] && grep -qxF "$RC_BLOCK_BEGIN" "$1"
}

rc_block_remove() {
  _rcf="$1"
  [ -f "$_rcf" ] || return 0
  rc_block_present "$_rcf" || return 0
  _rct="$(mktemp)" || return 1
  awk -v b="$RC_BLOCK_BEGIN" -v e="$RC_BLOCK_END" \
    '{ if ($0 == b) { skip = 1; blank = 0; next } if ($0 == e) { skip = 0; next } if (skip) next; if ($0 == "") { blank++; next } while (blank > 0) { print ""; blank-- } print } END { while (blank > 0) { print ""; blank-- } }' "$_rcf" > "$_rct"
  cat "$_rct" > "$_rcf"
  rm -f "$_rct"
  return 0
}

rc_block_add() {
  _rcf="$1"
  [ -f "$_rcf" ] || return 0
  rc_block_remove "$_rcf"
  [ -f "$_rcf.pre-raccourci" ] || cp -p "$_rcf" "$_rcf.pre-raccourci"
  {
    printf '\n%s\n' "$RC_BLOCK_BEGIN"
    printf '%s\n' '# Bloc géré par le paquet raccourci (retiré par : apt remove raccourci).'
    printf 'if [ -r %s ]; then . %s; fi\n' "$RC_LOADER" "$RC_LOADER"
    printf '%s\n' "$RC_BLOCK_END"
  } >> "$_rcf"
  return 0
}

rc_integrate_apply() {
  rc_block_add /etc/bash.bashrc
  rc_block_add /etc/zsh/zshrc
  return 0
}

rc_integrate_remove() {
  rc_block_remove /etc/bash.bashrc
  rc_block_remove /etc/zsh/zshrc
  return 0
}
