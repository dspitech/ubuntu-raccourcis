# catalog.awk : extrait les raccourcis annotés des fichiers shell.
# Sortie TSV : categorie, nom, usage, description, commande, fichier
# Annotations reconnues, juste au-dessus d'une fonction ou d'un alias :
#   # @desc: description     (obligatoire, sinon la fonction est considérée interne)
#   # @cat: categorie
#   # @usage: nom <arg> [arg]
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function reset() { desc = ""; cat = ""; usage = "" }
function squeeze(s) { gsub(/[ \t]+/, " ", s); return trim(s) }
function emit(name, cmd,    c, u) {
  c = (cat != "") ? cat : ((FILENAME ~ /custom/) ? "custom" : "misc")
  u = (usage != "") ? usage : name
  cmd = squeeze(cmd)
  if (length(cmd) > 150) cmd = substr(cmd, 1, 147) "..."
  if (cmd == "") cmd = name
  printf "%s\t%s\t%s\t%s\t%s\t%s\n", c, name, u, desc, cmd, FILENAME
  reset()
}
BEGIN { reset(); infn = 0 }
FNR == 1 { reset(); infn = 0 }
infn {
  if ($0 ~ /^\}/) { emit(fname, body); infn = 0; next }
  if ($0 ~ /^[ \t]*#/) next
  line = $0; sub(/[ \t]*\\$/, "", line)
  body = body " " line
  next
}
/^# @desc:/  { v = $0; sub(/^# @desc:[ \t]*/, "", v); desc = trim(v); next }
/^# @cat:/   { v = $0; sub(/^# @cat:[ \t]*/, "", v); cat = trim(v); next }
/^# @usage:/ { v = $0; sub(/^# @usage:[ \t]*/, "", v); usage = trim(v); next }
/^[A-Za-z0-9_.][A-Za-z0-9_.-]*[ \t]*\(\)/ {
  fname = $0; sub(/[ \t]*\(\).*/, "", fname)
  rest = $0; sub(/^[^(]*\(\)[ \t]*/, "", rest)
  if (desc == "") { reset(); next }
  if (rest ~ /\}[ \t]*$/) {
    sub(/^\{[ \t]*/, "", rest); sub(/\}[ \t]*$/, "", rest)
    emit(fname, rest); next
  }
  body = rest; sub(/^\{[ \t]*/, "", body); infn = 1; next
}
/^alias[ \t]/ {
  line = $0; sub(/^alias[ \t]+(--[ \t]+)?/, "", line)
  an = line; sub(/=.*/, "", an)
  av = line; sub(/^[^=]*=/, "", av); gsub(/^['"]|['"]$/, "", av)
  if (desc != "") emit(an, av); else reset()
  next
}
/^[^ \t#]/ { reset() }
