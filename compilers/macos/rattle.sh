#!/bin/sh
# Copyright © 2026 Rick Beerendonk

# Rattle only makes x86-64 Linux programs, so this runs the Linux compiler in a container.
# It also works on Linux with Docker.
# Usage: compilers/macos/rattle.sh run|prove PATH [ARGUMENT]...
# PATH is an example's folder, or any file inside it. The arguments go to the program.

set -eu

image=debian:trixie-slim@sha256:353279db7fe205451ab3aaf24621c31ce51c344b72fc8a1e9e8003dc03833747
examples=$(cd "$(dirname "$0")/../.." && pwd -P)

fail() {
  echo "error: $*" >&2
  exit 1
}

[ $# -ge 2 ] || fail "usage: rattle.sh run|prove PATH [ARGUMENT]..."
[ -e "$2" ] || fail "there is no file or folder $2"
if [ -d "$2" ]; then folder=$(cd "$2" && pwd -P); else folder=$(cd "$(dirname "$2")" && pwd -P); fi

# The example is the nearest folder that has src/main.rt or src/main.rs.
until [ -f "$folder/src/main.rt" ] || [ -f "$folder/src/main.rs" ]; do
  case $folder in
    "$examples"/*) folder=$(dirname "$folder") ;;
    *) fail "$2 is not in an example (open its src/main.rt)" ;;
  esac
done
[ -f "$examples/compilers/linux-x64/bin/rattle" ] || fail "the compiler is not installed; see '00 - Install/readme.md'"
docker info >/dev/null 2>&1 || fail "no container engine is running; see '00 - Install/readme.md'"

command=$1
shift 2
terminal=
if [ -t 0 ] && [ -t 1 ]; then terminal=-t; fi
inside=/examples${folder#"$examples"}
# The container has no network, and it can write only in the example's own folder.
exec docker run --rm -i $terminal --platform linux/amd64 --network none --user "$(id -u):$(id -g)" \
  --cap-drop ALL --security-opt no-new-privileges \
  --volume "$examples:/examples:ro" --volume "$folder:$inside" "$image" \
  bash /examples/compilers/linux-x64/rattle-project.sh "$command" "$inside" "$@"
