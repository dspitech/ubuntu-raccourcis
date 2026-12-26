#!/usr/bin/env bash
# build-deb.sh : construit dist/raccourci_<version>_all.deb à partir de src/ et packaging/DEBIAN/.
# Usage : ./build-deb.sh            (version lue dans src/usr/share/raccourci/VERSION)
# Variables : RACCOURCI_MAINTAINER pour surcharger le champ Maintainer.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG="raccourci"
VERSION="$(tr -d '[:space:]' < "$ROOT/src/usr/share/raccourci/VERSION")"
MAINTAINER="${RACCOURCI_MAINTAINER:-Raccourci Maintainers <raccourci-project@users.noreply.github.com>}"
OUT_DIR="$ROOT/dist"
DEB="$OUT_DIR/${PKG}_${VERSION}_all.deb"

command -v dpkg-deb >/dev/null 2>&1 || { echo "dpkg-deb est requis (sudo apt install dpkg)" >&2; exit 1; }
case "$VERSION" in
  [0-9]*) ;;
  *) echo "version invalide : $VERSION" >&2; exit 1 ;;
esac

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

echo "==> Préparation de l'arborescence ($PKG $VERSION)"
cp -a "$ROOT/src/." "$STAGE/"
mkdir -p "$STAGE/DEBIAN"

# Documentation, page de manuel et changelog compressés
DOC="$STAGE/usr/share/doc/$PKG"
mkdir -p "$DOC"
cp "$ROOT/README.md" "$DOC/README.md"
gzip -9n -c "$ROOT/CHANGELOG.md" > "$DOC/CHANGELOG.md.gz"
{
  printf '%s (%s) stable; urgency=low\n\n  * Voir CHANGELOG.md pour le détail des versions.\n\n' "$PKG" "$VERSION"
  printf ' -- %s  %s\n' "$MAINTAINER" "$(date -R)"
} | gzip -9n > "$DOC/changelog.gz"
gzip -9n "$STAGE/usr/share/man/man1/raccourci.1"

# Droits : dossiers 755, fichiers 644, exécutables explicites
find "$STAGE" -type d -exec chmod 0755 {} +
find "$STAGE" -type f -exec chmod 0644 {} +
chmod 0755 "$STAGE/usr/bin/raccourci" "$STAGE/etc/update-motd.d/99-raccourci" \
           "$STAGE/usr/share/raccourci/lib/cleanup.sh"

# Fichiers de contrôle
cp "$ROOT"/packaging/DEBIAN/{postinst,prerm,postrm,triggers} "$STAGE/DEBIAN/"
chmod 0755 "$STAGE/DEBIAN/postinst" "$STAGE/DEBIAN/prerm" "$STAGE/DEBIAN/postrm"
chmod 0644 "$STAGE/DEBIAN/triggers"

SIZE="$(du -sk --exclude=DEBIAN "$STAGE" | cut -f1)"
sed -e "s|@VERSION@|$VERSION|" -e "s|@SIZE@|$SIZE|" -e "s|@MAINTAINER@|$MAINTAINER|" \
    "$ROOT/packaging/DEBIAN/control" > "$STAGE/DEBIAN/control"

# Tout ce qui est dans /etc est un fichier de configuration suivi par dpkg
( cd "$STAGE" && find etc -type f | sed 's|^|/|' | LC_ALL=C sort ) > "$STAGE/DEBIAN/conffiles"
( cd "$STAGE" && find . -type f ! -path './DEBIAN/*' -printf '%P\0' | LC_ALL=C sort -z | xargs -0 md5sum ) > "$STAGE/DEBIAN/md5sums"

mkdir -p "$OUT_DIR"
echo "==> Construction du paquet"
dpkg-deb --root-owner-group -Zxz --build "$STAGE" "$DEB" >/dev/null
( cd "$OUT_DIR" && sha256sum "$(basename "$DEB")" > SHA256SUMS )

echo "==> Paquet prêt : $DEB"
dpkg-deb --info "$DEB" | sed -n '1,/^ Description/p'
echo "Installation : sudo apt install $DEB"
