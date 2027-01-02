#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/../.." && pwd)"
if [ "$#" -gt 2 ] || { [ "$#" -gt 0 ] && [ "$1" != --tools ]; }; then
  printf 'Usage: build-bootstrap.sh [--tools [NAME]]\n' >&2
  exit 2
fi
# An explicit compiler remains useful for predecessor/successor comparisons.
if [ -n "${TOWER_BOOTSTRAP_COMPILER:-}" ]; then
  test -x "$TOWER_BOOTSTRAP_COMPILER"
  bootstrap="$TOWER_BOOTSTRAP_COMPILER"
else
  # The published compiler that bootstrap/first.txt names, as in .githooks/check. It looks for LLVM in its folder "lib".
  read -r _ url sha256 _ < <(grep '^linux-x64 ' "$repo/bootstrap/first.txt")
  first="$HOME/.cache/tower/first-${sha256:0:8}"
  if [ ! -x "$first/tower" ]; then
    mkdir -p "$HOME/.cache/tower"
    new="$(mktemp -d "$first.XXXXXX")"
    trap 'rm -rf "$new"' EXIT
    printf 'Downloading the first compiler, %s\n' "$url" >&2
    curl --fail --location --proto =https --proto-redir =https --silent --show-error --retry 5 --connect-timeout 30 \
      --speed-time 60 --output "$new/archive" "$url"
    printf '%s  %s\n' "$sha256" "$new/archive" | sha256sum --check --quiet >&2
    tar -xzf "$new/archive" -C "$new"
    rm "$new/archive"
    ln -s "$("${LLVM_CONFIG:-llvm-config-19}" --libdir)" "$new/lib"
    chmod 755 "$new"
    # Another one may have been faster.
    mv -T "$new" "$first" 2>/dev/null || test -x "$first/tower"
  fi
  bootstrap="$first/tower"
fi
if [ "${1:-}" = --tools ]; then
  config="${LLVM_CONFIG:-llvm-config-19}"
  compiler_bin="$("$config" --bindir)"
  export PATH="$compiler_bin:$PATH"
  tools="${TOWER_TOOLS_BUILD:-$HOME/.cache/tower/tools}"
  # A standalone Playground build may share HOME with a different checkout.
  # Leave both that checkout's CMake tree and explicit build paths alone.
  if [[ -z ${TOWER_RELEASE_CHECK_DIR:-} && -z ${TOWER_TOOLS_BUILD:-} && -f "$tools/CMakeCache.txt" ]] &&
      ! grep -Fxq "CMAKE_HOME_DIRECTORY:INTERNAL=$repo" "$tools/CMakeCache.txt"; then
    tools="$repo/build/tools"
  fi
  cmake -S "$repo" -B "$tools" -G Ninja -DTOWER_TOOLS_ONLY=ON \
    -DTOWER_BOOTSTRAP_COMPILER="$bootstrap" -DTOWER_TOOL="${2:-}" -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER="$compiler_bin/clang" -DCMAKE_CXX_COMPILER="$compiler_bin/clang++" >&2
  cmake --build "$tools" --target tower-tools --parallel "${TOWER_BUILD_JOBS:-2}" >&2
  printf '%s/bin\n' "$tools"
else
  printf '%s\n' "$bootstrap"
fi
