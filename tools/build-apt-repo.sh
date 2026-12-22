#!/bin/bash
# Build the apt repository: the .deb files of each app's latest release, plus the package index.
#   tools/build-apt-repo.sh <out-dir>      <out-dir> must not exist or be empty
# The apps are listed in apt/apps.txt. Drafts and prereleases are left out; an app without a release is skipped.
# Any other failure stops the script, so a network error never publishes a repository with apps missing.
# Needs gh (signed in, or GH_TOKEN) and apt-ftparchive (Debian/Ubuntu: apt-utils).
# .github/workflows/apt-repo.yml runs this and pushes the result to the `apt` branch.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-}"
[ -n "$OUT" ] || { echo "usage: $0 <out-dir>" >&2; exit 1; }
mkdir -p "$OUT"
[ -z "$(ls -A "$OUT")" ] || { echo "$OUT is not empty" >&2; exit 1; }
cd "$OUT"
mkdir debs

while read -r repo; do
  tag="$(gh release list -R "$repo" --exclude-drafts --exclude-pre-releases --limit 100 \
         --json tagName,isLatest --jq '.[] | select(.isLatest) | .tagName' </dev/null)"
  if [ -z "$tag" ]; then echo "$repo: no release yet, skipped"; continue; fi
  gh release download "$tag" -R "$repo" --pattern '*.deb' --dir debs </dev/null
  echo "$repo: $tag"
done < <(grep -vE '^[[:space:]]*(#|$)' "$ROOT/apt/apps.txt")

# The box runs apt 0.7: it reads Packages.bz2 or .gz, not .xz.
apt-ftparchive packages debs > Packages
gzip -9nk Packages
bzip2 -9k Packages
# Written outside the folder first, so Release does not list itself.
release="$(mktemp)"
apt-ftparchive -o APT::FTPArchive::Release::Origin=FRKit -o APT::FTPArchive::Release::Label=FRKit \
  -o APT::FTPArchive::Release::Architectures=iphoneos-arm release . > "$release"
install -m 644 "$release" Release
rm -f "$release"
echo "$(grep -c '^Package:' Packages || true) package(s) in $OUT"
