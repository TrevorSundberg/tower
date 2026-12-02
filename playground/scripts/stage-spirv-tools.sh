# Sourced by the Linux release handoff before running a producer.
unpack_shader_tool_package() {
    local root=$1 archive=$2 digest=$3
    local url="https://deb.debian.org/debian/pool/main/s/${archive%%_*}/$archive"
    mkdir -p "$root"
    curl -fLsS --retry 2 "$url" -o "$root/$archive"
    printf '%s  %s\n' "$digest" "$root/$archive" | sha256sum --strict --check
    dpkg-deb --extract "$root/$archive" "$root"
}

stage_spirv_tools() {
    local root=$1 variant=$2 tool_path="$1/usr/bin:$PATH"
    if [[ $variant == windows-tooling ]] && ! command -v spirv-cross >/dev/null; then
        unpack_shader_tool_package "$root" spirv-cross_2021.01.15+1.3.239.0-1_amd64.deb \
            918cc2acc7e6e12bc5c00b694accfcbfb2d369936567b188af067c7213725080
        export PATH="$tool_path"
    fi
    if ! command -v spirv-as >/dev/null || ! command -v spirv-val >/dev/null || ! command -v spirv-dis >/dev/null; then
        unpack_shader_tool_package "$root" spirv-tools_2023.1-2_amd64.deb \
            51b1e7352dc84471623d7be38547009bd7b71ffaa1900e512060f8a22503f2dd
        export PATH="$tool_path"
        export SPIRV_SDK=${SPIRV_SDK:-"$root/usr"}
    fi
    # The indexed Metal producer passes an SDK root to the compiler.
    if [[ $variant == metal && -z ${SPIRV_SDK:-} ]] &&
        [[ ! -x /usr/bin/spirv-as || ! -x /usr/bin/spirv-val || ! -x /usr/bin/spirv-dis ]]; then
        local tool executable
        mkdir -p "$root/metal-sdk/bin"
        for tool in spirv-as spirv-val spirv-dis; do
            executable=$(type -P "$tool")
            ln -sfn -- "$(realpath -- "$executable")" "$root/metal-sdk/bin/$tool"
        done
        export SPIRV_SDK="$root/metal-sdk"
    fi
}
