#!/usr/bin/env bash
# run_tests.sh : suite de tests de raccourci (sans droits root, sans modifier le système).
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export RACCOURCI_HOME="$ROOT/src/usr/share/raccourci"
CLI="$ROOT/src/usr/bin/raccourci"
export HOME
HOME="$(mktemp -d)"
export XDG_CONFIG_HOME="$HOME/.config"
export NO_COLOR=1
trap 'rm -rf "$HOME"' EXIT

PASS=0
FAIL=0
ok()   { PASS=$((PASS + 1)); printf '  [OK] %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  [KO] %s\n' "$1"; }
check() { # description commande...
  local d="$1"; shift
  if "$@" >/dev/null 2>&1; then ok "$d"; else fail "$d"; fi
}
check_not() {
  local d="$1"; shift
  if "$@" >/dev/null 2>&1; then fail "$d"; else ok "$d"; fi
}

echo "Syntaxe"
for f in "$CLI" "$RACCOURCI_HOME"/lib/*.sh "$RACCOURCI_HOME"/modules/*.sh "$RACCOURCI_HOME/raccourci.sh" \
         "$ROOT"/build-deb.sh "$ROOT"/install.sh "$ROOT"/uninstall.sh "$ROOT"/scripts/*.sh \
         "$ROOT/src/etc/bash_completion.d/raccourci"; do
  check "bash -n $(basename "$f")" bash -n "$f"
done
for f in "$ROOT/src/etc/update-motd.d/99-raccourci" "$ROOT/src/etc/profile.d/raccourci.sh" \
         "$RACCOURCI_HOME/lib/integrate.sh" "$RACCOURCI_HOME/lib/cleanup.sh" "$ROOT"/packaging/DEBIAN/{postinst,prerm,postrm}; do
  if command -v dash >/dev/null 2>&1; then check "dash -n $(basename "$f")" dash -n "$f"; else check "sh -n $(basename "$f")" sh -n "$f"; fi
done

echo "Conventions"
check_not "aucun module n'active set -e/-u" grep -nE '^[[:space:]]*set -[a-z]*[eu]' "$RACCOURCI_HOME"/modules/*.sh "$RACCOURCI_HOME/lib/helpers.sh" "$RACCOURCI_HOME/raccourci.sh"
check_not "aucun tiret long, fleche ni emoji dans le projet" \
  grep -rIlP '[\x{2013}\x{2014}\x{2190}-\x{21FF}\x{2500}-\x{257F}\x{2600}-\x{27BF}\x{1F000}-\x{1FFFF}]' "$ROOT" --exclude-dir=.git --exclude-dir=dist --exclude=run_tests.sh
CATALOG="$("$CLI" _names | wc -l)"
[ "$CATALOG" -ge 150 ] && ok "au moins 150 raccourcis détectés ($CATALOG)" || fail "trop peu de raccourcis ($CATALOG)"
check_not "aucun nom de raccourci en double" bash -c "'$CLI' _names | sort | uniq -d | grep ."
BAD="$(awk -f "$RACCOURCI_HOME/lib/catalog.awk" "$RACCOURCI_HOME"/modules/*.sh | awk -F'\t' '$1 == "misc" || $4 == ""')"
[ -z "$BAD" ] && ok "chaque raccourci a une catégorie et une description" || fail "annotations manquantes : $BAD"
for n in up in un s info clean sys off reb st sta sto res ena logs err topcpu topmem killp .. ... .... - ll la lt tree mkcd bak ex own perm ff big \
         ippub iploc ports fw allow deny banlist genpass sshkey d dc dps dpsa dlog dsh dup ddown dres dclean gs ga gc gp gpl gl gb gco ngxtest ngxlog sslrenew r; do
  if "$CLI" _names | grep -qxF -- "$n"; then :; else fail "raccourci imposé absent : $n"; fi
done
ok "raccourcis imposés par le cahier des charges vérifiés"

echo "CLI"
check "list" "$CLI" list
check "list par catégorie" "$CLI" list docker
check "list alias de catégorie (reseau)" "$CLI" list reseau
check_not "catégorie inconnue refusée" "$CLI" list inconnue
check "search" "$CLI" search docker
check_not "search sans résultat renvoie une erreur" "$CLI" search zzzzintrouvablezzzz
check "which" "$CLI" which up
check "stats" "$CLI" stats
check "tip" "$CLI" tip
check "version" "$CLI" version
check "help" "$CLI" help
check "conflicts" "$CLI" conflicts
check "config list" "$CLI" config list
check_not "commande inconnue refusée" "$CLI" nimportequoi

echo "Raccourcis personnalisés"
check "add" "$CLI" add salut 'echo salut' 'Dit salut'
check "add visible dans list" bash -c "'$CLI' list custom | grep -q salut"
check "add visible dans search" bash -c "'$CLI' search salut | grep -q Dit"
check_not "add en double refusé" "$CLI" add salut 'echo x' 'doublon'
check_not "add d'un nom existant refusé" "$CLI" add up 'echo x' 'conflit'
check_not "add syntaxe invalide refusé" "$CLI" add casse 'echo (' 'syntaxe'
check_not "add nom invalide refusé" "$CLI" add 'a b' 'echo x' 'nom'
check_not "add mot réservé refusé" "$CLI" add while 'echo x' 'reserve'
check "run d'un raccourci personnalisé" bash -c "[ \"\$('$CLI' run salut monde)\" = 'salut monde' ]"
check "export" "$CLI" export "$HOME/export.sh"
check "remove" "$CLI" remove salut
check_not "remove inexistant refusé" "$CLI" remove salut
check "import (confirmé)" bash -c "echo o | '$CLI' import '$HOME/export.sh'"
check "doctor sans erreur de syntaxe" bash -c "'$CLI' doctor >/dev/null 2>&1; [ \$? -le 1 ]"

echo "Configuration"
check "config set" "$CLI" config set RACCOURCI_COLOR never
check "config get" bash -c "[ \"\$('$CLI' config get RACCOURCI_COLOR)\" = never ]"
check_not "config valeur invalide refusée" "$CLI" config set RACCOURCI_COLOR violet
check_not "config clé inconnue refusée" "$CLI" config set FOO bar

echo "Chargement dans les shells"
check "bash charge les raccourcis" env RACCOURCI_FORCE=1 bash -c ". '$RACCOURCI_HOME/raccourci.sh'; type up >/dev/null && type ll >/dev/null && type genpass >/dev/null"
check "alias in défini sous bash" env RACCOURCI_FORCE=1 bash -c "shopt -s expand_aliases; . '$RACCOURCI_HOME/raccourci.sh'; alias in"
check "rechargement sans double chargement" env RACCOURCI_FORCE=1 bash -c ". '$RACCOURCI_HOME/raccourci.sh'; . '$RACCOURCI_HOME/raccourci.sh'; type up"
check "chargement inactif en mode non interactif" bash -c ". '$RACCOURCI_HOME/raccourci.sh'; ! type up"
check "RACCOURCI_DISABLE désactive" env RACCOURCI_FORCE=1 RACCOURCI_DISABLE=1 bash -c ". '$RACCOURCI_HOME/raccourci.sh'; ! type up"
check "module désactivable" env RACCOURCI_FORCE=1 RACCOURCI_DISABLED_MODULES=git bash -c ". '$RACCOURCI_HOME/raccourci.sh'; ! type gs && type up"
check "genpass longueur" bash -c "RACCOURCI_FORCE=1; . '$RACCOURCI_HOME/raccourci.sh'; [ \"\$(genpass 20 | tr -d '\n' | wc -c)\" -eq 20 ]"
check "calc" bash -c "RACCOURCI_FORCE=1; . '$RACCOURCI_HOME/raccourci.sh'; [ \"\$(calc '2*(3+4)')\" = 14 ]"
check_not "calc refuse l'injection" bash -c "RACCOURCI_FORCE=1; . '$RACCOURCI_HOME/raccourci.sh'; calc 'system(\"id\")'"
check "mkcd et bak" bash -c "RACCOURCI_FORCE=1; . '$RACCOURCI_HOME/raccourci.sh'; mkcd '$HOME/a/b' && touch f && bak f | grep -q 'f.bak_'"
check "ex (tar.gz)" bash -c "RACCOURCI_FORCE=1; . '$RACCOURCI_HOME/raccourci.sh'; cd '$HOME' && mkdir -p src && echo x > src/f && tar czf t.tar.gz src && ex t.tar.gz out && [ -f out/src/f ]"
check "perm refuse un code invalide" bash -c "RACCOURCI_FORCE=1; . '$RACCOURCI_HOME/raccourci.sh'; ! perm 999 '$HOME'"
if command -v zsh >/dev/null 2>&1; then
  check "zsh charge les raccourcis" env RACCOURCI_FORCE=1 zsh -c ". '$RACCOURCI_HOME/raccourci.sh'; whence up >/dev/null && whence ll >/dev/null && whence tree >/dev/null"
  check "genpass sous zsh" env RACCOURCI_FORCE=1 zsh -c ". '$RACCOURCI_HOME/raccourci.sh'; [ \"\$(genpass 16 | tr -d '\n' | wc -c)\" -eq 16 ]"
  check "ex sous zsh" env RACCOURCI_FORCE=1 zsh -c ". '$RACCOURCI_HOME/raccourci.sh'; cd '$HOME' && rm -rf out2 && ex t.tar.gz out2 && [ -f out2/src/f ]"
else
  echo "  [--] zsh absent : tests zsh ignorés"
fi

echo "Intégration (bloc rc)"
TF="$HOME/bashrc"
printf '# bashrc de test\n[ -z "$PS1" ] && return\n' > "$TF"
(
  # shellcheck source=/dev/null
  . "$RACCOURCI_HOME/lib/integrate.sh"
  rc_block_add "$TF"; rc_block_add "$TF"
  [ "$(grep -c '>>> raccourci >>>' "$TF")" -eq 1 ]
) && ok "bloc ajouté une seule fois (idempotent)" || fail "bloc non idempotent"
(
  # shellcheck source=/dev/null
  . "$RACCOURCI_HOME/lib/integrate.sh"
  rc_block_remove "$TF"
  ! grep -q raccourci "$TF" && [ "$(wc -l < "$TF")" -le 3 ]
) && ok "bloc retiré proprement" || fail "retrait du bloc incomplet"

echo "Bannière"
check "MOTD s'exécute" env RACCOURCI_COLOR=never sh "$ROOT/src/etc/update-motd.d/99-raccourci"
check "MOTD affiche les raccourcis essentiels" bash -c "sh '$ROOT/src/etc/update-motd.d/99-raccourci' | grep -q 'Raccourcis essentiels'"

echo
printf 'Résultat : %d réussis, %d échoués\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
