#!/bin/bash
# Copyright © 2026 Rick Beerendonk

# Runs in x86-64 Linux: directly on Linux, in a container on macOS, in WSL 2 or a container on Windows.
# Usage: rattle-project.sh run|prove PATH [ARGUMENT]...
# PATH is a project folder, or any file inside one. The arguments go to the program.
# run compiles without proofs and starts the program; prove checks the project's contracts and proofs.

set -euo pipefail

here=$(dirname "$(realpath "${BASH_SOURCE[0]}")")
rattle=${RATTLE:-$here/bin/rattle}
library=${RATTLE_LIBRARY:-$here/library}
proofs=${RATTLE_PROOFS:-$here/proofs}
crates=(core os access heap global alloc std)

fail() {
  echo "error: $*" >&2
  exit 1
}

[ $# -ge 2 ] || fail "usage: rattle-project.sh run|prove PATH [ARGUMENT]..."
command=$1
[ -e "$2" ] || fail "there is no file or folder $2"
[ -f "$rattle" ] || fail "there is no compiler at $rattle; see '00 - Install/readme.md'"
# Unpacking a zip file can drop this permission.
[ -x "$rattle" ] || chmod +x "$rattle"

# The project is the nearest folder above PATH that has src/main.rt or src/main.rs.
project=$(realpath "$2")
until [ -f "$project/src/main.rt" ] || [ -f "$project/src/main.rs" ]; do
  [ "$project" != / ] || fail "$2 is not in a Rattle project (no src/main.rt or src/main.rs above it)"
  project=$(dirname "$project")
done
cd "$project"
root=src/main.rt
[ -f "$root" ] || root=src/main.rs
mkdir -p build

# Every folder NAME with a src/lib.rt is a library crate that the program can use.
compile() {
  local crate file inputs=() own=()
  for crate in "${crates[@]}"; do inputs+=("$crate=$library/$crate/$crate.rti"); done
  for file in */src/lib.rt; do
    [ -f "$file" ] || continue
    crate=${file%%/*}
    [[ $crate =~ ^[a-z][a-z0-9_]*$ ]] || fail "$crate is not a name for a crate: use lowercase letters, digits, and _"
    inputs+=("$crate=$file,core,std")
    own+=("$crate")
  done
  "$rattle" build --unproved --crate-name program --output build/program \
    --library-crates "$(IFS=,; echo "${crates[*]}")" "${inputs[@]}" "program=$root$(printf ",%s" core std ${own[@]+"${own[@]}"})"
}

# A trial keeps its cache in build/prove, so the next one checks only what changed.
prove() {
  local crate name file options=(--logic-hashes "$proofs/logic.hashes" --checked-logic "$proofs/checked")
  [ -d "$proofs/checked" ] || fail "there are no files for proofs at $proofs; see '00 - Install/readme.md'"
  while read -r name; do options+=(--logic "$name=$proofs/logic/$name"); done < "$proofs/logic.names"
  for crate in core std; do
    options+=(--interface "$library/$crate/$crate.rti" --codegen-interface "$library/$crate/$crate.rtc")
  done
  for crate in "${crates[@]}"; do
    options+=(--contracts "$proofs/contracts/$crate/$crate.contracts" --records "$proofs/contracts/$crate/$crate.contracts.records")
  done
  while IFS= read -r file; do
    case $file in
      ./specs/*) options+=(--spec "${file#./specs/}=${file#./}") ;;
      ./lemmas/*) options+=(--spec "Lemmas/${file#./lemmas/}=${file#./}") ;;
      ./proofs/Impls.antt | ./proofs/Impls/*) options+=(--spec ".${file}=${file#./}" --antt "${file#./proofs/}=${file#./}") ;;
      ./proofs/*) options+=(--antt "${file#./proofs/}=${file#./}") ;;
    esac
  done < <(find . -path ./build -prune -o -name '*.antt' -print | LC_ALL=C sort)
  mkdir -p build/prove
  "$rattle" theorem --trial --crate-name program --threads "$(nproc)" "${options[@]}" --untracked \
    --output build/prove/theorem "$root"
  echo "No open proofs. This is a trial check, not Rattle's final verdict."
}

case $command in
  run)
    compile
    exec build/program "${@:3}"
    ;;
  prove) prove ;;
  *) fail "unknown command $command" ;;
esac
