#!/bin/sh
# Copyright © 2026 Rick Beerendonk

# Downloads Rattle's compiler and installs it in compilers/linux-x64. Run it once.
# The archive is an unofficial build, so its hash is checked and it only runs in a container without network access.

set -eu

url=https://github.com/Decryptu/rattle-prebuilt/releases/download/build-3237c1496/rattle-bootstrapped.tar.zst
sha256=90d6f508b55c08c34d7ed2f948891975eb593b5cfc6d047a7a9200d4191fb03c
compilers=$(cd "$(dirname "$0")/.." && pwd -P)
archive=$compilers/.download/rattle-bootstrapped.tar.zst

docker info >/dev/null 2>&1 || { echo "error: no container engine is running; see '00 - Install/readme.md'" >&2; exit 1; }
hash() { if command -v shasum >/dev/null; then shasum -a 256 "$1"; else sha256sum "$1"; fi | cut -d ' ' -f 1; }

mkdir -p "$compilers/.download"
if [ ! -f "$archive" ] || [ "$(hash "$archive")" != "$sha256" ]; then
  echo "Downloading the compiler (286 MB)"
  curl --fail --location --output "$archive" "$url"
fi
[ "$(hash "$archive")" = "$sha256" ] || { rm "$archive"; echo "error: the download has the wrong hash" >&2; exit 1; }

docker build --quiet --platform linux/amd64 --tag rattle-examples-setup "$compilers/build" >/dev/null
docker run --rm --platform linux/amd64 --network none --cap-drop ALL --security-opt no-new-privileges \
  --user "$(id -u):$(id -g)" --env "THREADS=${THREADS:-4}" \
  --volume "$compilers/build:/build:ro" --volume "$compilers/.download:/download:ro" --volume "$compilers/linux-x64:/output" \
  rattle-examples-setup bash /build/install.sh /download/rattle-bootstrapped.tar.zst /output
