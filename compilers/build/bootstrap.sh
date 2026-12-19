#!/bin/bash
# Copyright © 2026 Rick Beerendonk

# Builds the Rattle compiler from source in a Debian container, on an arm64 or x86-64 processor.
# It follows Rattle's own bootstrap.sh, with two differences: AnTT is built for the container's own
# processor, so the first stages need no emulation, and a run goes on after the last stage that finished.
# Usage: bootstrap.sh WORK    WORK is a folder on a Linux file system; it needs about 20 GB.

set -euo pipefail

commit=3237c1496
work=$1
export CARGO_HOME=$work/cargo RUSTUP_HOME=$work/rustup DEBIAN_FRONTEND=noninteractive
export PATH=$CARGO_HOME/bin:$PATH

apt-get -qq update
apt-get -qq install -y --no-install-recommends ca-certificates curl file gawk gcc git libc6-dev procps >/dev/null
[ -x "$CARGO_HOME/bin/rustup" ] ||
  curl -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal --default-toolchain none
[ -d "$work/rattle/.git" ] || git clone --quiet --depth 1 https://github.com/anthropics/rattle "$work/rattle"
[ "$(git -C "$work/rattle" rev-parse --short=9 HEAD)" = "$commit" ] || { echo "error: the source is not at $commit" >&2; exit 1; }

cd "$work/rattle/antt"
rustup target add x86_64-unknown-linux-musl
cargo fetch --locked

# Fails now, and not after hours, if this machine can't run a static x86-64 program.
probe=$(mktemp -d)
echo 'fn main() { println!("x86-64 programs run here"); }' > "$probe/probe.rs"
rustc --target x86_64-unknown-linux-musl -Clinker=rust-lld -o "$probe/probe" "$probe/probe.rs"
"$probe/probe"

cd "$work/rattle/rattle"
mkdir -p build/done build/stage{1..5}

stage() {
  if [ -e "build/done/$1" ]; then echo "Stage $1 is already done"; return 1; fi
  echo "Stage $1 starts at $(date +%H:%M:%S)"
}

if stage 0; then
  (
    RUSTFLAGS=$(grep -o -- '-C[^"]*' bazel/rust.bzl | xargs)
    export RUSTFLAGS CARGO_TARGET_DIR=$PWD/build/native
    cd ../antt
    cargo build --release --locked --package antt
  )
  install -D build/native/release/antt build/cargo/release/antt
fi

source bootstrap/steps.sh
export ANTT_CACHE_DIR=$PWD/build/stage1/antt-cache

if [ ! -e build/done/0 ]; then
  generate_sources
  touch build/done/0
fi
bootstrap/mounts/generate.sh

if stage 1; then
  compile_with_antt build/stage1/bootstrap
  touch build/done/1
fi

if stage 2; then
  compile_with_prover build/stage1/bootstrap build/stage2
  build_image
  link build/stage1/bootstrap build/stage2 rattle --image $image
  touch build/done/2
fi

if stage 3; then
  optimize build/stage2/rattle build/stage3
  link build/stage2/rattle build/stage3 rattle --image $image
  touch build/done/3
fi

for number in 4 5; do
  if stage $number; then
    before=build/stage$((number - 1))
    optimize $before/rattle build/stage$number -O3 --profile compiler/cli/rattle/profile.txt
    link $before/rattle build/stage$number rattle --image $image
    touch build/done/$number
  fi
done

diff --recursive --brief build/stage4 build/stage5
install build/stage5/rattle build/rattle
echo "Stages 4 and 5 are equal at $(date +%H:%M:%S)"
sha256sum build/rattle
