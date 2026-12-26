# shellcheck shell=bash
# 06-git.sh : versioning rapide
# Note : "gs" masque Ghostscript dans le shell interactif (voir : raccourci conflicts).

# @desc: Statut git concis avec la branche
# @cat: git
# @usage: gs
gs() {
  _rc_tool git git || return 1
  git status -sb
}

# @desc: Ajoute des fichiers (tout si aucun argument)
# @cat: git
# @usage: ga [fichiers]
ga() {
  _rc_tool git git || return 1
  if [ $# -eq 0 ]; then git add -A; else git add "$@"; fi
}

# @desc: Commit avec message (les guillemets sont optionnels)
# @cat: git
# @usage: gc "message"
gc() {
  _rc_tool git git || return 1
  _rc_need 'gc "message"' "${1:-}" || return 1
  git commit -m "$*"
}

# @desc: Ajoute tout puis commit avec message
# @cat: git
# @usage: gac "message"
gac() {
  _rc_tool git git || return 1
  _rc_need 'gac "message"' "${1:-}" || return 1
  git add -A && git commit -m "$*"
}

# @desc: Pousse la branche courante
# @cat: git
# @usage: gp
gp() {
  _rc_tool git git || return 1
  git push "$@"
}

# @desc: Récupère et fusionne les changements distants (pull)
# @cat: git
# @usage: gpl
gpl() {
  _rc_tool git git || return 1
  git pull "$@"
}

# @desc: Historique graphique (25 derniers commits par défaut)
# @cat: git
# @usage: gl [nombre]
gl() {
  _rc_tool git git || return 1
  git log --graph --abbrev-commit --decorate --date=relative \
    --format='%C(yellow)%h%C(reset) %C(green)(%ar)%C(reset) %s %C(bold blue)<%an>%C(reset)%C(auto)%d%C(reset)' \
    --all -n "${1:-25}"
}

# @desc: Liste les branches avec leur dernier commit
# @cat: git
# @usage: gb
gb() {
  _rc_tool git git || return 1
  git branch -vv "$@"
}

# @desc: Change de branche ou restaure un fichier (checkout)
# @cat: git
# @usage: gco <branche|fichier>
gco() {
  _rc_tool git git || return 1
  _rc_need 'gco <branche|fichier>' "${1:-}" || return 1
  git checkout "$@"
}

# @desc: Crée une branche et s'y place
# @cat: git
# @usage: gnew <branche>
gnew() {
  _rc_tool git git || return 1
  _rc_need 'gnew <branche>' "${1:-}" || return 1
  git checkout -b "$1"
}

# @desc: Différences non commitées
# @cat: git
# @usage: gd [fichier]
gd() {
  _rc_tool git git || return 1
  git diff "$@"
}

# @desc: Annule le dernier commit en gardant les modifications
# @cat: git
# @usage: gundo
gundo() {
  _rc_tool git git || return 1
  git reset --soft HEAD~1
}

# @desc: Met les modifications de côté (stash)
# @cat: git
# @usage: gst
gst() {
  _rc_tool git git || return 1
  git stash push "$@"
}

# @desc: Récupère les modifications mises de côté (stash pop)
# @cat: git
# @usage: gsp
gsp() {
  _rc_tool git git || return 1
  git stash pop
}

# @desc: Clone un dépôt
# @cat: git
# @usage: gcl <url> [dossier]
gcl() {
  _rc_tool git git || return 1
  _rc_need 'gcl <url> [dossier]' "${1:-}" || return 1
  git clone "$@"
}
