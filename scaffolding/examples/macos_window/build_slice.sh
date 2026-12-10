# Called by package.sh on the cross-build host. Emit Ninja's paths and the
# executable's Make-style depfile separately, since their escape rules differ.
ninja_path() { local s=${1//\$/\$\$}; s=${s// /\$ }; printf '%s' "${s//:/\$:}"; }
make_path() { local s=${1//\\/\\\\}; s=${s//\$/\$\$}; s=${s//#/\\#}; printf '%s' "${s// /\\ }"; }
ninja_argument() { local s; printf -v s '%q' "$1"; printf '%s' "${s//\$/\$\$}"; }

build_slice() (
    arch=$1
    cpu=$arch
    if [[ $arch == x86_64 ]]; then cpu=x64; fi
    triple=$arch-apple-macos11
    slice=$out/slices/$arch
    mkdir -p "$slice"
    cd "$slice"
    runtime=$runtime_dir/runtime-macos-$cpu.ll
    compiler_inputs=$(ninja_path "$tc")
    if [[ $driver != "$tc" ]]; then compiler_inputs+=" $(ninja_path "$driver")"; fi
    inputs=("$system_tbd" "$vulkan/lib/libvulkan.1.dylib" "$sdl/SDL3")
    {
        printf 'TowerVulkanWindow: sample.o runtime.o'
        for f in "${inputs[@]}" "$runtime"; do printf ' %s' "$(make_path "$f")"; done
        printf '\n'
    } >link.inputs.new
    if ! cmp -s link.inputs.new link.inputs; then mv link.inputs.new link.inputs; else rm link.inputs.new; fi
    cat >build.ninja <<NINJA
rule compile
  command = $(ninja_argument "$tc") \$in --library --emit object --target $triple --jobs 1 --bedrock $(ninja_argument "${TOWER_WINDOW_MODULE_ROOT:-$root/scaffolding}/bedrock.tower") --foundation $(ninja_argument "${TOWER_WINDOW_MODULE_ROOT:-$root/scaffolding}/foundation.tower") --depfile sample.o.d -o \$out
  depfile = sample.o.d
  description = COMPILE $arch sample
rule runtime
  command = opt-19 -passes=internalize,globaldce -internalize-public-api-list=$runtime_exports \$in -o runtime.bc && llc-19 -mtriple=$triple -relocation-model=pic -filetype=obj runtime.bc -o \$out
  description = RUNTIME $arch
rule link
  command = ld64.lld-19 -arch $arch -platform_version macos 12.0 12.0 -e _bundle_main -rpath '@executable_path/../Frameworks' \$in -o \$out && cp link.inputs TowerVulkanWindow.d
  depfile = TowerVulkanWindow.d
  description = LINK $arch
build sample.o: compile $(ninja_path "$entry") | $compiler_inputs
build runtime.o: runtime $(ninja_path "$runtime")
build TowerVulkanWindow: link sample.o runtime.o $(ninja_path "${inputs[0]}") $(ninja_path "${inputs[1]}") $(ninja_path "${inputs[2]}") | $(ninja_path "$runtime") link.inputs
NINJA
    ninja -j1 TowerVulkanWindow
)
