#!/usr/bin/env bash
# The complete check in a small Debian, for example ./build.sh or ./build.sh --list (docs/ci/check.md).
# "./build.sh --old" starts the old recipe, which Jenkins still runs, in the image of docker/Dockerfile. Or the command behind it.
set -euo pipefail
cd "$(dirname "$0")"
if [[ ${1:-} == --old ]]; then
  shift
  if (( $# == 0 )); then set -- bash internal.sh; fi
  set -- tower_build "$@"
  export TOWER_BUILD_JOBS="${TOWER_BUILD_JOBS:-2}"
  docker build --platform linux/amd64 -t tower_build docker
else
  set -- tower_check sh .githooks/check "$@"
  docker build --platform linux/amd64 -t tower_check - <<'IMAGE'
FROM debian:12-slim
# The compiler in bootstrap/linux-x64 starts with this LLVM, and this Clang links the check program. That downloads the rest.
# The Git outside notes other numbers for each file than this one sees. So this one only compares times and sizes, or it
# would read all files again.
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates clang-19 curl git libc6-dev \
    && git config --system core.checkStat minimal && rm -rf /var/lib/apt/lists/*
IMAGE
fi
# The clone has the same path as outside, so what earlier runs found out still counts.
home=/tmp/tower-home
options=(--rm --init --platform linux/amd64 --shm-size=1g -w "$PWD" --tmpfs $home:mode=1777 -e HOME=$home -e npm_config_cache=$home/.cache/npm)
case $OSTYPE in
msys* | cygwin*)
  # Docker reads and writes a folder of Windows many times slower than its own disk. The check reads the clone only
  # once and does everything else in its cache, so that is a volume.
  export MSYS_NO_PATHCONV=1
  options+=(--user 0 -v tower_cache:$home/.cache -v "$(cygpath -m "$PWD"):$PWD") ;;
*)
  cache="${TOWER_DOCKER_CACHE:-$HOME/.cache/tower-docker}"
  mkdir -p "$cache"
  options+=(--user "$(id -u):$(id -g)" -v "$cache:$home/.cache" -v "$PWD:$PWD") ;;
esac
[[ -z ${TOWER_BUILD_JOBS:-} ]] || options+=(-e TOWER_BUILD_JOBS)
docker run "${options[@]}" "$@"
