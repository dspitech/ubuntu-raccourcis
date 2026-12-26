#!/usr/bin/env bash
# install.sh : installe raccourci sur Ubuntu ou Debian.
#
#   curl -fsSL https://raw.githubusercontent.com/dspitech/ubuntu-raccourcis/main/install.sh | sudo bash
#   curl -fsSL .../install.sh | sudo bash -s -- --version 1.0.0
#   sudo ./install.sh --local        (depuis un clone : construit puis installe le paquet)
#
# Options : --version X.Y.Z, --repo compte/depot, --local, --no-recommends, -y, -h
# Le script installe toujours le paquet Debian : le système reste propre et désinstallable par apt.
set -euo pipefail

REPO="dspitech/ubuntu-raccourcis"
VERSION=""
LOCAL=0
RECOMMENDS=1

say() { printf '==> %s\n' "$*"; }
die() { printf 'Erreur : %s\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --version) VERSION="${2:-}"; [ -n "$VERSION" ] || die "--version demande une valeur"; shift ;;
    --repo) REPO="${2:-}"; [ -n "$REPO" ] || die "--repo demande une valeur"; shift ;;
    --local) LOCAL=1 ;;
    --no-recommends) RECOMMENDS=0 ;;
    -y|--yes) ;;
    -h|--help) sed -n '2,10p' "$0" 2>/dev/null | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "option inconnue : $1" ;;
  esac
  shift
done

[ "$(id -u)" -eq 0 ] || die "droits root requis : relancez avec sudo"
command -v apt-get >/dev/null 2>&1 || die "apt-get introuvable : ce script cible Ubuntu et Debian"
command -v dpkg >/dev/null 2>&1 || die "dpkg introuvable"

APT_OPTS=(-y)
[ "$RECOMMENDS" = "0" ] && APT_OPTS+=(--no-install-recommends)
export DEBIAN_FRONTEND=noninteractive

TMP="$(mktemp -d)"
chmod 755 "$TMP"
trap 'rm -rf "$TMP"' EXIT

if [ "$LOCAL" = "1" ]; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  [ -x "$HERE/build-deb.sh" ] || die "build-deb.sh introuvable : --local doit être lancé depuis un clone du dépôt"
  say "Construction du paquet depuis $HERE"
  "$HERE/build-deb.sh" >/dev/null
  DEB="$(ls -1t "$HERE"/dist/raccourci_*_all.deb | head -n 1)"
  cp "$DEB" "$TMP/"
  DEB_PATH="$TMP/$(basename "$DEB")"
else
  say "Installation des prérequis (curl, ca-certificates)"
  apt-get update -qq
  apt-get install -y -qq curl ca-certificates >/dev/null
  if [ -z "$VERSION" ]; then
    say "Recherche de la dernière version de $REPO"
    TAG="$(curl -fsSL --proto '=https' --tlsv1.2 "https://api.github.com/repos/$REPO/releases/latest" | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1 || true)"
    [ -n "$TAG" ] || die "aucune release trouvée pour $REPO"
    VERSION="${TAG#v}"
  fi
  TAG="v${VERSION#v}"
  VERSION="${VERSION#v}"
  FILE="raccourci_${VERSION}_all.deb"
  BASE="https://github.com/$REPO/releases/download/$TAG"
  say "Téléchargement de $FILE"
  curl -fL --proto '=https' --tlsv1.2 -o "$TMP/$FILE" "$BASE/$FILE" || die "téléchargement impossible : $BASE/$FILE"
  curl -fL --proto '=https' --tlsv1.2 -o "$TMP/SHA256SUMS" "$BASE/SHA256SUMS" || die "somme de contrôle introuvable"
  ( cd "$TMP" && grep -F "  $FILE" SHA256SUMS | sha256sum -c - >/dev/null ) || die "somme SHA-256 invalide : installation annulée"
  say "Intégrité vérifiée (SHA-256)"
  chmod 644 "$TMP/$FILE"
  DEB_PATH="$TMP/$FILE"
fi

say "Installation du paquet"
apt-get install "${APT_OPTS[@]}" "$DEB_PATH"

cat <<'EOF'

raccourci est installé.
  Ouvrez un nouveau terminal (ou lancez : exec $SHELL) pour charger les raccourcis.
  raccourci            liste tous les raccourcis
  r                    recherche interactive
  raccourci doctor     diagnostic et dépendances (raccourci doctor --fix pour tout installer)
  Désinstaller :       raccourci uninstall
EOF
