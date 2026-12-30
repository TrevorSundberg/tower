#!/bin/sh
# Download into a private directory. Only select a version after verification.
install_tower() (
    set -eu
    die() { printf 'tower: %s\n' "$*" >&2; exit 1; }
    fetch() {
        if command -v curl >/dev/null 2>&1; then
            curl -qfsSL --proto '=https' "$1" -o "$2"
        else
            wget -qO "$2" "$1"
        fi
    }
    case "$(uname -s):$(uname -m)" in
        Linux:x86_64) platform=linux-x64 ;;
        Linux:aarch64|Linux:arm64) platform=linux-arm64 ;;
        Darwin:x86_64) platform=macos-x64 ;;
        Darwin:arm64) platform=macos-arm64 ;;
        *) die "Unsupported host. Use https://tower-lang.org/playground/" ;;
    esac
    [ "$#" -le 1 ] || die "Expected latest, vX.Y.Z or a released commit"
    repo=TrevorSundberg/tower
    releases="https://github.com/$repo/releases"
    home="$HOME/.tower"
    mkdir -p "$home/versions"
    tmp=$(mktemp -d "$home/.install.XXXXXXXX")
    trap 'rm -rf "$tmp"' EXIT
    trap 'exit 1' HUP INT TERM
    version=${1-latest}
    tag_pattern='v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)'
    case "$version" in *[!v0-9a-f.]*)
        [ "$version" = latest ] || die "Expected latest, vX.Y.Z or a full released commit" ;;
    esac
    commit=
    if printf '%s\n' "$version" | grep -Eq '^[0-9a-f]{40}$'; then
        commit=$version
        fetch "$releases/latest/download/releases.txt" "$tmp/index" || die "Could not read the release index"
        version=$(awk -v sha="$commit" 'NF == 2 && $2 == sha { tag=$1; n++ } END { if (n == 1) print tag }' "$tmp/index")
        printf '%s\n' "$version" | grep -Eq "^$tag_pattern\$" || die "No unique release for commit $commit"
    fi
    if [ "$version" = latest ]; then
        url=$releases/latest/download
    else
        printf '%s\n' "$version" | grep -Eq "^$tag_pattern\$" || die "Expected latest, vX.Y.Z or a full released commit"
        url=$releases/download/$version
    fi
    fetch "$url/release.txt" "$tmp/release" || die "No published release for $version"
    [ "$(wc -l <"$tmp/release")" -eq 1 ] &&
        grep -Eq "^$tag_pattern [0-9a-f]{40}\$" "$tmp/release" || die "Invalid release metadata"
    read -r tag revision <"$tmp/release"
    [ "$version" = latest ] || [ "$version" = "$tag" ] || die "Release tag mismatch"
    [ -z "$commit" ] || [ "$commit" = "$revision" ] || die "Commit $commit has no published release"
    url=$releases/download/$tag
    name=tower-$platform.tar.gz
    fetch "$url/SHA256SUMS" "$tmp/sums"
    fetch "$url/$name" "$tmp/$name"
    hash=$(awk -v name="$name" '$2 == name { print $1 }' "$tmp/sums")
    printf '%s\n' "$hash" | grep -Eq '^[0-9a-f]{64}$' || die "Missing checksum for $name"
    if command -v sha256sum >/dev/null 2>&1; then
        actual=$(sha256sum <"$tmp/$name")
    else
        actual=$(shasum -a 256 <"$tmp/$name")
    fi
    [ "${actual%% *}" = "$hash" ] || die "Checksum mismatch for $name"
    tar -xzf "$tmp/$name" -C "$tmp"
    [ "$(cat "$tmp/tower/lib/version.txt")" = "Tower $tag ($revision)" ] || die "Compiler revision mismatch"
    destination="$home/versions/$tag"
    if [ -e "$destination" ] || [ -L "$destination" ]; then
        [ ! -L "$destination" ] && diff -qr "$tmp/tower" "$destination" >/dev/null ||
            die "Existing installation differs at $destination"
        "$destination/tower" --version
    else
        "$tmp/tower/tower" --version
        mv "$tmp/tower" "$destination"
    fi
    if [ -L "$home/bin" ]; then
        readlink "$home/bin" | grep -Eq "^versions/$tag_pattern\$" || die "Existing link at $home/bin"
    elif [ -e "$home/bin" ]; then
        die "Existing directory at $home/bin"
    fi
    ln -sfn "versions/$tag" "$home/bin"
    case ":${PATH-}:" in *:"$home/bin":*) exit 0 ;; esac
    case "${SHELL-}" in
        */zsh) profile=${ZDOTDIR:-$HOME}/.zshrc ;;
        */bash) profile=$HOME/.bashrc; [ "$(uname -s)" != Darwin ] || profile=$HOME/.bash_profile ;;
        *) profile=$HOME/.profile ;;
    esac
    line='export PATH="$HOME/.tower/bin:$PATH"'
    if ! grep -Fqx "$line" "$profile" 2>/dev/null; then
        printf '\n%s\n' "$line" >>"$profile"
    fi
    printf 'Open a new terminal or run %s\n' "$line"
)
install_tower "$@"
