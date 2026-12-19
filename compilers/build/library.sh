#!/bin/bash
# Copyright © 2026 Rick Beerendonk

# Compiles Rattle's standard library to the files that `rattle build` links, without proofs.
# It runs the same steps as the Bazel rule `rattle_library` (bazel/rules.bzl), inside x86-64 Linux.
# Usage: library.sh RATTLE SOURCE OUTPUT    SOURCE is the folder rattle/ of Rattle's repository.

set -euo pipefail

[ $# -eq 3 ] || { echo "usage: library.sh RATTLE SOURCE OUTPUT" >&2; exit 1; }
rattle=$(realpath "$1")
source=$(realpath "$2")
mkdir -p "$3"
output=$(realpath "$3")
threads=${THREADS:-4}

# Each crate comes after its dependencies.
crates=(core os access heap global alloc std)
library=$(IFS=,; echo "${crates[*]}")
declare -A needs=(
  [core]=""
  [os]="core"
  [access]="core os"
  [heap]="core access os"
  [global]="core"
  [alloc]="core global"
  [std]="core access alloc global heap os"
)

# step CRATE STEP OUTPUT ARGUMENT...
step() {
  "$rattle" "$2" --crate-name "$1" --library-crates "$library" --threads "$threads" --output "$3" "${@:4}"
}

# Sets `below` to the options that name the interfaces of a crate's dependencies.
set_below() {
  local crate
  below=()
  for crate in ${needs[$1]}; do
    below+=(--interface "$output/$crate/$crate.rti" --codegen-interface "$output/$crate/$crate.rtc")
  done
}

echo "Interfaces"
for crate in "${crates[@]}"; do
  mkdir -p "$output/$crate"
  set_below "$crate"
  step "$crate" interface "$output/$crate/$crate.rti" --codegen-output "$output/$crate/$crate.rtc" \
    "${below[@]}" "$source/library/$crate/src/lib.rt"
done

echo "Code"
for crate in "${crates[@]}"; do
  set_below "$crate"
  step "$crate" bodies "$output/$crate/$crate.rtb" --export-output "$output/$crate/$crate.rtg" \
    "${below[@]}" "$source/library/$crate/src/lib.rt"
done

# A crate's code may copy any function below it, so this comes after all the bodies.
earlier=()
for crate in "${crates[@]}"; do
  step "$crate" object "$output/$crate/$crate.rts" -O3 "$output/$crate/$crate.rtb" "${earlier[@]}"
  earlier+=("$output/$crate/$crate.rtb")
done
echo "The library is in $output"
