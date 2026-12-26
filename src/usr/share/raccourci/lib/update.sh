# shellcheck shell=bash
# update.sh : mise à jour de la suite depuis GitHub (ou depuis le dépôt APT si configuré).

rc_latest_tag() {
  curl -fsSL --proto '=https' --tlsv1.2 --max-time 15 \
    "https://api.github.com/repos/${RACCOURCI_GITHUB_REPO}/releases/latest" 2>/dev/null |
    sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1
}

rc_cmd_update() {
  local check=0 force=0 tag latest tmp deb sums newest
  while [ $# -gt 0 ]; do
    case "$1" in
      --check) check=1 ;;
      --force) force=1 ;;
      -y|--yes) RC_ASSUME_YES=1 ;;
      *) die "option inconnue : $1" ;;
    esac
    shift
  done
  rc_need_cmd curl
  if [ "$force" = "0" ] && { [ -e /etc/apt/sources.list.d/raccourci.list ] || [ -e /etc/apt/sources.list.d/raccourci.sources ]; }; then
    info "dépôt APT détecté : mise à jour via apt"
    [ "$check" = "1" ] && { apt-cache policy raccourci; return 0; }
    rc_sudo apt-get update && rc_sudo apt-get install --only-upgrade -y raccourci
    return $?
  fi
  info "recherche de la dernière version sur GitHub (${RACCOURCI_GITHUB_REPO})"
  tag="$(rc_latest_tag || true)"
  [ -n "$tag" ] || die "impossible de lire la dernière release de ${RACCOURCI_GITHUB_REPO} (réseau ou aucune release)"
  latest="${tag#v}"
  newest="$(printf '%s\n%s\n' "$RC_VERSION" "$latest" | sort -V | tail -n 1)"
  if [ "$latest" = "$RC_VERSION" ] || { [ "$newest" = "$RC_VERSION" ] && [ "$force" = "0" ]; }; then
    ok "raccourci est à jour (version $RC_VERSION)"
    return 0
  fi
  say "Version installée : $RC_VERSION"
  say "Version disponible : $latest"
  [ "$check" = "1" ] && return 0
  rc_confirm "Mettre à jour maintenant ?" || die "mise à jour annulée"
  tmp="$(mktemp -d)"
  chmod 755 "$tmp"
  deb="raccourci_${latest}_all.deb"
  sums="SHA256SUMS"
  local base="https://github.com/${RACCOURCI_GITHUB_REPO}/releases/download/${tag}"
  curl -fL --proto '=https' --tlsv1.2 -o "$tmp/$deb" "$base/$deb" || { rm -rf "$tmp"; die "téléchargement impossible : $base/$deb"; }
  curl -fL --proto '=https' --tlsv1.2 -o "$tmp/$sums" "$base/$sums" || { rm -rf "$tmp"; die "somme de contrôle introuvable : $base/$sums"; }
  ( cd "$tmp" && grep -F "  $deb" "$sums" | sha256sum -c - >/dev/null ) || { rm -rf "$tmp"; die "somme SHA-256 invalide, mise à jour annulée"; }
  ok "intégrité vérifiée (SHA-256)"
  chmod 644 "$tmp/$deb"
  if rc_sudo apt-get install -y "$tmp/$deb"; then
    rm -rf "$tmp"
    ok "raccourci $latest installé. Ouvrez un nouveau terminal."
    return 0
  fi
  rm -rf "$tmp"
  die "l'installation du paquet a échoué"
}
