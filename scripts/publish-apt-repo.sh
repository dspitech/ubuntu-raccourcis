#!/usr/bin/env bash
# publish-apt-repo.sh : construit un dépôt APT statique (compatible GitHub Pages).
# Usage : ./scripts/publish-apt-repo.sh <dossier_des_deb> <dossier_de_sortie>
# Variables : GPG_KEY_ID (empreinte de la clé de signature), GPG_PASSPHRASE (facultatif).
# Sans GPG_KEY_ID le dépôt n'est pas signé (les clients devront utiliser [trusted=yes]).
set -euo pipefail

DEBS="${1:?dossier des .deb requis}"
OUT="${2:?dossier de sortie requis}"
SUITE="stable"
COMPONENT="main"
ARCHS="amd64 arm64 armhf all"

command -v dpkg-scanpackages >/dev/null 2>&1 || { echo "dpkg-scanpackages requis (sudo apt install dpkg-dev)" >&2; exit 1; }
command -v apt-ftparchive >/dev/null 2>&1 || { echo "apt-ftparchive requis (sudo apt install apt-utils)" >&2; exit 1; }

rm -rf "$OUT"
mkdir -p "$OUT/pool/$COMPONENT"
cp "$DEBS"/*.deb "$OUT/pool/$COMPONENT/"

cd "$OUT"
for arch in $ARCHS; do
  dir="dists/$SUITE/$COMPONENT/binary-$arch"
  mkdir -p "$dir"
  dpkg-scanpackages --multiversion "pool/$COMPONENT" /dev/null > "$dir/Packages" 2>/dev/null
  gzip -9nk "$dir/Packages"
  xz -9k "$dir/Packages"
done

apt-ftparchive \
  -o APT::FTPArchive::Release::Origin="raccourci" \
  -o APT::FTPArchive::Release::Label="raccourci" \
  -o APT::FTPArchive::Release::Suite="$SUITE" \
  -o APT::FTPArchive::Release::Codename="$SUITE" \
  -o APT::FTPArchive::Release::Architectures="$ARCHS" \
  -o APT::FTPArchive::Release::Components="$COMPONENT" \
  -o APT::FTPArchive::Release::Description="Depot APT du projet raccourci" \
  release "dists/$SUITE" > "dists/$SUITE/Release"

if [ -n "${GPG_KEY_ID:-}" ]; then
  GPG_ARGS=(--batch --yes --pinentry-mode loopback --local-user "$GPG_KEY_ID")
  [ -n "${GPG_PASSPHRASE:-}" ] && GPG_ARGS+=(--passphrase "$GPG_PASSPHRASE")
  gpg "${GPG_ARGS[@]}" --armor --detach-sign -o "dists/$SUITE/Release.gpg" "dists/$SUITE/Release"
  gpg "${GPG_ARGS[@]}" --clearsign -o "dists/$SUITE/InRelease" "dists/$SUITE/Release"
  gpg --batch --yes --armor --export "$GPG_KEY_ID" > raccourci.asc
  gpg --batch --yes --export "$GPG_KEY_ID" > raccourci.gpg
  echo "Dépôt signé avec la clé $GPG_KEY_ID"
else
  echo "ATTENTION : GPG_KEY_ID absent, dépôt non signé" >&2
fi

touch .nojekyll
cat > index.html <<'EOF'
<!doctype html>
<html lang="fr"><head><meta charset="utf-8"><title>Dépôt APT raccourci</title></head>
<body><h1>Dépôt APT raccourci</h1>
<p>Consultez le README du projet pour la procédure d'ajout du dépôt.</p></body></html>
EOF
echo "Dépôt généré dans $OUT"
