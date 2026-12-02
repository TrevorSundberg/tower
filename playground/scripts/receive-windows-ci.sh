#!/usr/bin/env bash
# Git Bash on the Windows Actions runners. The dispatcher supplies the digest
# from Jenkins; GitHub serves only as a byte transport for the selected asset.
set -euo pipefail
case ${1:-} in macho-linker|published-target-executables|windows-tooling-inputs) ;; *) exit 2 ;; esac
[[ $# == 2 && $REVISION =~ ^[a-f0-9]{40}$ && $ASSET_ID =~ ^[1-9][0-9]*$ && $ARCHIVE_SHA256 =~ ^[a-f0-9]{64}$ ]] ||
    { echo 'Expected a full revision, numeric release asset ID and SHA-256' >&2; exit 2; }
# The Windows checkout stays shallow. Compare against the main commit for this dispatch.
head=$(git rev-parse --verify HEAD)
if [[ $head != "$REVISION" ]]; then
    relation=$(gh api "repos/$GITHUB_REPOSITORY/compare/$REVISION...$head" --jq .status)
    [[ $relation == ahead ]] || { echo 'Input revision must be reachable from main' >&2; exit 1; }
    git fetch --no-tags --depth=1 origin "$REVISION"
fi
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
asset="repos/$GITHUB_REPOSITORY/releases/assets/$ASSET_ID"
name=$(gh api "$asset" --jq .name)
[[ $name == "$1-$REVISION.tar.gz" ]] || { echo "Unexpected release asset $name" >&2; exit 1; }
gh api -H 'Accept: application/octet-stream' "$asset" > "$stage/package.tar.gz"
(cd "$stage" && printf '%s  package.tar.gz\n' "$ARCHIVE_SHA256" | sha256sum --strict --check)
mkdir "$stage/inputs"
(
    cd "$stage/inputs"
    tar -xzf ../package.tar.gz
    printf '%s\n' "$REVISION" | cmp - source-revision
    sha256sum --strict --check SHA256SUMS
)
git checkout --quiet --detach "$REVISION"
[[ ! -e $2 ]] || { echo "Input directory already exists: $2" >&2; exit 1; }
mv -- "$stage/inputs" "$2"
