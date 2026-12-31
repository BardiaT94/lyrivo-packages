#!/bin/bash
# Brings the repositories to a version of Lyrivo that is out, on the computer that has the key "Lyrivo packages":
#
#     ./update.sh 0.5.0 [--local]
#
# The release has its .deb and .rpm from the workflow "Linux packages". This makes the package for Arch and puts it
# beside them, signs the lists of all three repositories, and pushes them: the workflow here then publishes them.
# With --local nothing leaves this computer. Needs makepkg, gpg, gh, and createrepo_c from PyPI in
# ~/.local/share/lyrivo-packages/venv.
set -euo pipefail
site=$(dirname "$(readlink -f "$0")")
key=7C1777FA4FCE7226513BA579AF822B96CA7EC688
repo=BardiaT94/Lyrivo
version=${1:-}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { sed -n '2,9p' "$0"; exit 1; }
deb=lyrivo_${version}_amd64.deb
rpm=lyrivo-$version-1.x86_64.rpm
arch=lyrivo-$version-1-x86_64.pkg.tar.zst
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
sign() { gpg --batch --yes --local-user $key "$@"; }
sum() { sha256sum "$1" | cut -d ' ' -f 1; }

mkdir "$work/release" "$work/arch" "$work/rpm"
gh release download "v$version" -R $repo -D "$work/release" -p "$deb" -p "$rpm" -p SHA256SUMS -p lyrivo-linux-x86_64.tar.gz
(cd "$work/release" && sha256sum -c SHA256SUMS)

# Arch
packing=$(gh api "repos/$repo/commits/main" -q .sha)
curl -sfL -o "$work/arch/lyrivo-packaging-$version.tar.gz" "https://github.com/$repo/archive/$packing.tar.gz"
cp "$work/release/lyrivo-linux-x86_64.tar.gz" "$work/arch/lyrivo-$version.tar.gz"
tar -xzOf "$work/arch/lyrivo-packaging-$version.tar.gz" "Lyrivo-$packing/packaging/arch/PKGBUILD" |
    sed "s/^pkgver=.*/pkgver=$version/; s/PACKAGING/$packing/" |
    awk -v a="$(sum "$work/arch/lyrivo-$version.tar.gz")" -v b="$(sum "$work/arch/lyrivo-packaging-$version.tar.gz")" '/SKIP/ { sub(/SKIP/, n++ ? b : a) } { print }' > "$work/arch/PKGBUILD"
(cd "$work/arch" && PKGEXT=.pkg.tar.zst PACKAGER='BardiaT94 <BardiaT94@users.noreply.github.com>' makepkg --nodeps --noconfirm)
sign --detach-sign -o "$work/arch/$arch.sig" "$work/arch/$arch"
(cd "$work/arch" && repo-add -q --include-sigs lyrivo.db.tar.gz "$arch")
rm -rf "$site/arch"
mkdir -p "$site/arch/x86_64"
cp "$work/arch/lyrivo.db.tar.gz" "$site/arch/x86_64/lyrivo.db"
cp "$work/arch/lyrivo.files.tar.gz" "$site/arch/x86_64/lyrivo.files"
cp "$work/arch/$arch.sig" "$site/arch/x86_64/"
sign --detach-sign -o "$site/arch/x86_64/lyrivo.db.sig" "$site/arch/x86_64/lyrivo.db"

# Debian and Ubuntu
stable=$site/apt/dists/stable
rm -rf "$site/apt"
mkdir -p "$stable/main/binary-amd64"
control() { ar p "$work/release/$deb" control.tar.xz | bsdtar -xOf - ./control; }
{
    control | sed '/^Description:/,$d'
    printf 'Filename: pool/main/%s\nSize: %s\nSHA256: %s\n' "$deb" "$(stat -c %s "$work/release/$deb")" "$(sum "$work/release/$deb")"
    control | sed -n '/^Description:/,$p'
    echo
} > "$stable/main/binary-amd64/Packages"
gzip -9nk "$stable/main/binary-amd64/Packages"
(
    cd "$stable"
    printf 'Origin: Lyrivo\nLabel: Lyrivo\nSuite: stable\nCodename: stable\nArchitectures: amd64\nComponents: main\nDate: %s\nSHA256:\n' "$(LC_ALL=C date -Ru)"
    for f in main/binary-amd64/Packages main/binary-amd64/Packages.gz; do printf ' %s %s %s\n' "$(sum $f)" "$(stat -c %s $f)" "$f"; done
) > "$work/Release"
mv "$work/Release" "$stable/Release"
sign --clearsign -o "$stable/InRelease" "$stable/Release"
sign --armor --detach-sign -o "$stable/Release.gpg" "$stable/Release"

# Fedora
cp "$work/release/$rpm" "$work/rpm/"
~/.local/share/lyrivo-packages/venv/bin/createrepo_c -q "$work/rpm"
rm -rf "$site/rpm"
mkdir -p "$site/rpm"
cp -r "$work/rpm/repodata" "$site/rpm/"
sign --armor --detach-sign -o "$site/rpm/repodata/repomd.xml.asc" "$site/rpm/repodata/repomd.xml"

# What the workflow adds from the release.
{
    echo "$(sum "$work/release/$deb") apt/pool/main/$deb v$version"
    echo "$(sum "$work/release/$rpm") rpm/$rpm v$version"
    echo "$(sum "$work/arch/$arch") arch/x86_64/$arch v$version"
} > "$site/files.txt"
gpg --armor --export $key > "$site/lyrivo.asc"
gpg --export $key > "$site/lyrivo.gpg"
[ "${2:-}" != --local ] || exit 0
gh release upload "v$version" -R $repo --clobber "$work/arch/$arch"
cd "$site"
git add -A
git diff --cached --quiet || git commit -q -m "Lyrivo $version"
git push -q origin HEAD:main
echo "Pushed. GitHub publishes it in a minute or two."
