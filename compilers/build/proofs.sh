#!/bin/bash
# Copyright © 2026 Rick Beerendonk

# Prepares what `rattle-project.sh prove` reads: the checked logic and the contracts of the standard library.
# It runs the steps `logic` and `contracts` as Rattle's Bazel rules do (bazel/proofs.bzl), after library.sh.
# The library's own proofs are not checked here, so a proof in an example rests on the library's contracts.
# Usage: proofs.sh RATTLE SOURCE OUTPUT LIBRARY    SOURCE is the folder rattle/ of Rattle's repository.

set -euo pipefail

[ $# -eq 4 ] || { echo "usage: proofs.sh RATTLE SOURCE OUTPUT LIBRARY" >&2; exit 1; }
rattle=$(realpath "$1")
source=$(realpath "$2")
mkdir -p "$3"
output=$(realpath "$3")
library=$(realpath "$4")
threads=${THREADS:-4}
export LC_ALL=C

cd "$source"
# This function writes the one library that is computed, to build/call-table.
(
  source bootstrap/steps.sh
  rm -rf build/call-table
  write_call_table build/call-table/src
)

rm -rf "$output/logic" "$output/checked"
mkdir -p "$output/logic"
: > "$output/logic.hashes"
: > "$output/logic.names"
sed -En '/name = "(compiler_logic|stated_logic|logic)"/,/^\)/ s|.*"//(.*)": "(.*)",|\1 \2|p' bazel/BUILD.bazel |
  sed 's|^antt:std |../antt/lib |; s|^antt:text |../antt/lib/native-text |; s|^antt:native |../antt/lib/native |
    s|^antt:reals |../antt/lib/reals |; s|^antt:|../antt/port/|; s|^logic/linux/table |build/call-table |' |
  while read -r folder name; do
    mapfile -t files < <(find -L "$folder/src" -name '*.antt' -printf '%P\n' | sort)
    [ ${#files[@]} -gt 0 ] || { echo "error: the logic library $name has no files in $folder/src" >&2; exit 1; }
    mkdir -p "$output/logic/$name"
    (cd "$folder/src" && cp -L --parents "${files[@]}" "$output/logic/$name/")
    bash bazel/hash_library.sh "$name" "$output/logic/$name" "${files[@]}" >> "$output/logic.hashes"
    echo "$name" >> "$output/logic.names"
  done

logic=(--logic-hashes "$output/logic.hashes")
while read -r name; do logic+=(--logic "$name=$output/logic/$name"); done < "$output/logic.names"

echo "Logic: $(wc -l < "$output/logic.names") libraries"
"$rattle" logic --crate-name logic --threads "$threads" "${logic[@]}" --output "$output/checked"

# The order and the type depths are those of library/*/BUILD.bazel.
declare -A needs=([core]="" [os]="core" [access]="core os" [heap]="core os access" [global]="core"
  [alloc]="core global" [std]="core os access heap global alloc")
declare -A depth=([core]=2 [os]=1 [access]=0 [heap]=4 [global]=128 [alloc]=6 [std]=9)

for crate in core os access heap global alloc std; do
  echo "Contracts of $crate"
  mkdir -p "$output/contracts/$crate"
  names=$crate
  options=()
  for below in ${needs[$crate]}; do
    names=$below,$names
    options+=(--interface "$library/$below/$below.rti" --codegen-interface "$library/$below/$below.rtc"
      --contracts "$output/contracts/$below/$below.contracts")
  done
  while IFS= read -r file; do
    case $file in
      specs/*) options+=(--antt "${file#specs/}=library/$crate/$file") ;;
      lemmas/*) options+=(--antt "Lemmas/${file#lemmas/}=library/$crate/$file") ;;
      proofs/Impls.antt | proofs/Impls/*) options+=(--antt "../$file=library/$crate/$file") ;;
    esac
  done < <(find -L "library/$crate" -name '*.antt' -printf '%P\n' | sort)
  "$rattle" contracts --crate-name "$crate" --library-crates "$names" --threads "$threads" "${logic[@]}" \
    --checked-logic "$output/checked" --max-type-depth "${depth[$crate]}" "${options[@]}" --untracked \
    --output "$output/contracts/$crate/$crate.contracts" "library/$crate/src/lib.rt"
done
echo "The files for proofs are in $output"
