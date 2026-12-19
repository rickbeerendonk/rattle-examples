#!/bin/bash
# Copyright © 2026 Rick Beerendonk

# Unpacks the compiler, then compiles the standard library and prepares the files for proofs.
# macos/setup.sh and windows/setup.ps1 start it in a container without network access.
# Usage: install.sh ARCHIVE OUTPUT

set -euo pipefail

sha256=f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0
here=$(dirname "$(realpath "${BASH_SOURCE[0]}")")
archive=$1
output=$2
work=$(mktemp -d)

echo "Unpacking the compiler"
tar --use-compress-program=unzstd --no-same-owner -xf "$archive" -C "$work"
source=$work/rattle/rattle
echo "$sha256  $source/build/rattle" | sha256sum --check --quiet

echo "Compiling the standard library (a few minutes)"
bash "$here/library.sh" "$source/build/rattle" "$source" "$work/library"
echo "Preparing the files for proofs (this takes longer)"
bash "$here/proofs.sh" "$source/build/rattle" "$source" "$work/proofs" "$work/library"

rm -rf "$output"/{bin,library,proofs}
mkdir -p "$output/bin"
cp "$source/build/rattle" "$output/bin/rattle"
cp -r "$work/library" "$work/proofs" "$output/"
echo "Rattle is installed in compilers/linux-x64"
