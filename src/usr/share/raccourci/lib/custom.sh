# shellcheck shell=bash
# custom.sh : raccourcis personnalisés persistants (~/.raccourci_custom ou /etc/raccourci/custom.sh).
# Chaque raccourci est un bloc de fonction annoté, donc listé et recherché comme les autres.

rc_custom_target() {
  if [ "$1" = "1" ]; then printf '%s' "$RC_CUSTOM_GLOBAL"; else printf '%s' "$RC_CUSTOM_USER"; fi
}

rc_custom_valid_name() {
  case "$1" in
    ''|[!A-Za-z_]*|*[!A-Za-z0-9_-]*) return 1 ;;
  esac
  [ "${#1}" -le 32 ] || return 1
  case "$1" in _rc_*) return 1 ;; esac
  local reserved=" if then else elif fi case esac for while until do done in function select time coproc "
  case "$reserved" in
    *" $1 "*) return 1 ;;
  esac
  return 0
}

rc_custom_has() {
  [ -f "$1" ] && grep -qxF "# raccourci:begin $2" "$1"
}

rc_custom_write() { # fichier contenu_temp global
  if [ "$3" = "1" ]; then
    rc_sudo mkdir -p /etc/raccourci
    rc_sudo tee -a "$1" >/dev/null < "$2"
  else
    cat "$2" >> "$1"
  fi
}

rc_custom_add() {
  local global=0 force=0 name cmd desc suffix usage tmp target
  while [ $# -gt 0 ]; do
    case "$1" in
      -g|--global) global=1; shift ;;
      -f|--force) force=1; shift ;;
      --) shift; break ;;
      -*) die "option inconnue : $1" ;;
      *) break ;;
    esac
  done
  [ $# -ge 2 ] || die 'usage : raccourci add [--global] [--force] <nom> "<commande>" ["<description>"]'
  name="$1"; cmd="$2"; desc="${3:-Raccourci personnalisé}"
  rc_custom_valid_name "$name" || die "nom invalide : $name (lettres, chiffres, _ et -, 32 caractères max, sans mot réservé)"
  case "$cmd$desc" in *$'\n'*) die "la commande et la description doivent tenir sur une seule ligne" ;; esac
  target="$(rc_custom_target "$global")"
  if rc_custom_has "$target" "$name"; then
    [ "$force" = "1" ] || die "'$name' existe déjà (utilisez --force pour le remplacer)"
    rc_custom_remove "$( [ "$global" = "1" ] && echo --global )" "$name" >/dev/null
  fi
  if rc_name_exists "$name" && [ "$force" != "1" ]; then
    die "'$name' est déjà un raccourci existant (utilisez --force pour le masquer)"
  fi
  suffix=' "$@"'
  usage="$name"
  case "$cmd" in
    *'$@'*|*'$*'*) suffix="" ;;
    *'$1'*) suffix=""; usage="$name <arg>" ;;
  esac
  tmp="$(mktemp)"
  {
    printf '# raccourci:begin %s\n' "$name"
    printf '# @desc: %s\n' "$desc"
    printf '# @cat: custom\n'
    printf '# @usage: %s\n' "$usage"
    printf '%s() {\n' "$name"
    printf '  %s%s\n' "$cmd" "$suffix"
    printf '}\n'
    printf '# raccourci:end %s\n' "$name"
  } > "$tmp"
  if ! bash -n "$tmp" 2>/dev/null; then
    bash -n "$tmp" || true
    rm -f "$tmp"
    die "la commande contient une erreur de syntaxe, raccourci non ajouté"
  fi
  rc_custom_write "$target" "$tmp" "$global"
  rm -f "$tmp"
  ok "raccourci '$name' ajouté dans $target"
  say "Disponible dans les nouveaux terminaux (ou : exec \$SHELL)."
}

rc_custom_remove() {
  local global=0 name tmp target
  while [ $# -gt 0 ]; do
    case "$1" in
      -g|--global) global=1; shift ;;
      "") shift ;;
      *) break ;;
    esac
  done
  [ $# -eq 1 ] || die "usage : raccourci remove [--global] <nom>"
  name="$1"
  target="$(rc_custom_target "$global")"
  rc_custom_has "$target" "$name" || die "raccourci personnalisé introuvable : $name (dans $target)"
  tmp="$(mktemp)"
  awk -v b="# raccourci:begin $name" -v e="# raccourci:end $name" \
    '$0 == b { skip = 1; next } $0 == e { skip = 0; next } !skip { print }' "$target" > "$tmp"
  if [ "$global" = "1" ]; then rc_sudo tee "$target" >/dev/null < "$tmp"; else cat "$tmp" > "$target"; fi
  rm -f "$tmp"
  ok "raccourci '$name' supprimé"
}

rc_custom_edit() {
  local ed="${VISUAL:-${EDITOR:-}}" target="$RC_CUSTOM_USER"
  [ "${1:-}" = "--global" ] && target="$RC_CUSTOM_GLOBAL"
  if [ -z "$ed" ]; then
    if rc_has nano; then ed="nano"; else ed="vi"; fi
  fi
  if [ "$target" = "$RC_CUSTOM_GLOBAL" ]; then rc_sudo "$ed" "$target"; else "$ed" "$target"; fi
  if [ -f "$target" ] && ! bash -n "$target" 2>/dev/null; then
    warn "erreur de syntaxe dans $target : corrigez-la, sinon elle s'affichera à chaque ouverture de terminal"
    return 1
  fi
  return 0
}

rc_custom_export() {
  [ -f "$RC_CUSTOM_USER" ] || die "aucun raccourci personnalisé : $RC_CUSTOM_USER"
  if [ -n "${1:-}" ]; then
    cp -- "$RC_CUSTOM_USER" "$1" && ok "exporté vers $1"
  else
    cat "$RC_CUSTOM_USER"
  fi
}

rc_custom_import() {
  local file="${1:-}" names n tmp added=0
  if [ -z "$file" ] || [ ! -f "$file" ]; then die "usage : raccourci import <fichier>"; fi
  bash -n "$file" 2>/dev/null || die "erreur de syntaxe dans $file"
  names="$(sed -n 's/^# raccourci:begin //p' "$file")"
  [ -n "$names" ] || die "aucun bloc '# raccourci:begin' dans $file"
  say "Le fichier va ajouter du code exécuté dans votre shell. Raccourcis trouvés :"
  printf '%s\n' "$names" | sed 's/^/  /'
  rc_confirm "Importer ceux qui n'existent pas encore ?" || die "import annulé"
  for n in $(printf '%s\n' "$names"); do
    if rc_custom_has "$RC_CUSTOM_USER" "$n"; then warn "ignoré (existe déjà) : $n"; continue; fi
    tmp="$(mktemp)"
    awk -v b="# raccourci:begin $n" -v e="# raccourci:end $n" '$0 == b { p = 1 } p { print } $0 == e { p = 0 }' "$file" > "$tmp"
    cat "$tmp" >> "$RC_CUSTOM_USER"
    rm -f "$tmp"
    added=$((added + 1))
  done
  ok "$added raccourci(s) importé(s)"
}
