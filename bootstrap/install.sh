#!/usr/bin/env bash
# Install the public development bootstrap into a user-owned prefix.
set -euo pipefail
unset CDPATH

die() { printf '%s\n' "$*" >&2; exit 1; }

[[ $# == 1 && -n $1 ]] || die "Usage: install.sh PREFIX"
host=$(uname -sm)
[[ $host == 'Linux x86_64' ]] || die "Unsupported host: $host (requires Linux x86_64)"
command -v clang-19 >/dev/null || die "Missing clang-19. Install the Linux x64 LLVM/Clang 19 prerequisites."

revision=6c0d137c7e6c049eac7fb976238f0d7f9306daa8
url="https://raw.githubusercontent.com/TrevorSundberg/tower/$revision/bootstrap/linux-x64"
sums=7824921290256933c4e55450507e80b575b6e0da4d8fb8335d95ea004ff17aa7
installed_sums=e78575b18ab1327214f14ebd17029cd35271cfd3fdaca978ccc03d5bc4d0a0db
check_list() {
    printf '%s  SHA256SUMS\n' "$1" | sha256sum --strict --check --quiet >&2
}
check_package() {
    sha256sum --strict --check --quiet SHA256SUMS >&2
    ./tower --version >&2
}

mkdir -p -- "$1"
cd -P -- "$1"
[[ -O . ]] || die "Install prefix must be owned by the current user: $PWD"
dest=$PWD/linux-x64
if [[ ! -e $dest && ! -L $dest ]]; then
    stage=$(mktemp -d -- "$PWD/.tower-install.XXXXXXXX")
    trap 'rm -rf -- "$stage"' EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
    (
        cd -- "$stage"
        umask 022
        fetch=(curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https'
               --connect-timeout 15 --max-time 120 --retry 2)
        "${fetch[@]}" --output SHA256SUMS "$url/SHA256SUMS"
        check_list "$sums"
        # Only the authenticated public inventory supplies paths to curl.
        files=()
        while read -r digest path; do
            # The pinned package uses the old filename for the compiler.
            output=$path
            if [[ $path == towerc ]]; then output=tower; fi
            files+=(--output "$output" "$url/$path")
            printf '%s  %s\n' "$digest" "$output"
        done < SHA256SUMS > SHA256SUMS.installed
        mv -- SHA256SUMS.installed SHA256SUMS
        check_list "$installed_sums"
        "${fetch[@]}" --create-dirs --fail-early --parallel --parallel-max 4 "${files[@]}"
        chmod 755 tower
        check_package
    )
    # On a concurrent install GNU mv -n leaves the losing stage in place.
    mv -nT -- "$stage" "$dest" || [[ -e $dest || -L $dest ]]
    if [[ ! -e $stage ]]; then
        printf '%s\n' "$dest/tower"
        exit 0
    fi
fi
[[ -d $dest && ! -L $dest && -f $dest/SHA256SUMS ]] || die "Install destination is occupied: $dest"
(
    cd -- "$dest"
    check_list "$installed_sums" || die "Checksum list differs at $dest. Use a fresh prefix to keep this installation."
    check_package
)
printf '%s\n' "$dest/tower"
