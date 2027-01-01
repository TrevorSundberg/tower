#!/usr/bin/env bash
# The checks that this computer can run itself, on the files of this checkout.
# Linux x64: the complete recipe. Elsewhere: the set that docs/ci/platform-checks.md
# lists, and at the end what was left out and why. On Windows start it from Git Bash.
#
# .githooks/pre-commit runs the complete recipe in Docker first and then this file. It
# puts the site and the other outputs of that run here and sets TOWER_RECIPE_OUTPUT.
# --without-site runs only what needs none of these, --with-site only the rest, in the
# same checkout. The hook runs the first part while the recipe runs.
# TOWER_LLVM_ROOT (Windows): an LLVM from install_windows_llvm.ps1. Installed if unset.
set -euo pipefail
cd "$(dirname "$0")"
repo=$PWD
case $(uname -sm) in
  'Linux x86_64') exec bash internal.sh ;;
  'Linux aarch64' | 'Linux arm64') platform=linux-arm64 browsers=full ;;
  'Darwin arm64') platform=macos-arm64 browsers=full ;;
  'Darwin x86_64') platform=macos-x64 browsers=full ;;
  MINGW*' x86_64' | MSYS*' x86_64') platform=windows-x64 browsers=full ;;
  *) echo "Tower has no checks for $(uname -sm)" >&2; exit 2 ;;
esac
part=${1:-all}
case $part in all | --without-site | --with-site) ;; *) echo "Unknown argument $part" >&2; exit 2 ;; esac
node -e 'process.exit(process.versions.node.split(".")[0] < 22 ? 1 : 0)' || { echo "The checks need Node 22 or later, found $(node --version)" >&2; exit 1; }
passed=0
left=()
check() {
  local name=$1 start=$SECONDS
  shift
  echo "== $platform: $name"
  "$@" || { echo "FAILED on $platform: $name" >&2; exit 1; }
  passed=$((passed + 1))
  echo "== passed in $((SECONDS - start))s: $name"
}
leave_out() { left+=("$1: $2"); }

# Windows has a compiler of its own in bootstrap/windows-x64. It builds the compiler of
# this checkout, and that one builds the programs and pages below.
windows_compiler() {
  local script
  if [[ ! -d $TOWER_LLVM_ROOT ]]; then
    script=$(cygpath -w playground/scripts/install_windows_llvm.ps1)
    powershell -NoProfile -ExecutionPolicy Bypass -File "$script" "$(cygpath -w "$TOWER_LLVM_ROOT")" || return
  fi
  rm -rf build/check
  TOWER_LLVM_ROOT=$(cygpath -w "$TOWER_LLVM_ROOT") TOWER_BUILD_JOBS=8 powershell -NoProfile -ExecutionPolicy Bypass \
    -File "$(cygpath -w playground/scripts/build_windows_x64.ps1)" "$(cygpath -w build/check/compiler)"
}
# Use the freshly built native compiler so this exercises GetFullPathNameA.
windows_embedded_text() (
  cd build/check || return
  mkdir -p assets || return
  printf '%s\n' 'tower-payload' > assets/worker.js || return
  printf '%s\n' 'import tower;' 'import embedded.worker as worker;' \
    'export fn read_text(): u8* { return worker.data(); }' > embed.tower || return
  local file compile=(compiler/tower.exe embed.tower --jobs 1 --library --target wasm32-unknown-unknown
    --foundation "$repo/scaffolding/foundation.tower" --emit llvm --depfile embed.d -o embed.ll --embed-text)
  # Keep Git Bash from rewriting the paths under test.
  export MSYS2_ARG_CONV_EXCL='worker='
  for file in assets/worker.js 'assets\worker.js' "$(cygpath -m "$PWD/assets/worker.js")" "$(cygpath -w "$PWD/assets/worker.js")"; do
    "${compile[@]}" "worker=$file" || return
    grep -Fq 'tower-payload' embed.ll && grep -Fq '/assets/worker.js' embed.d || return 1
  done
  if "${compile[@]}" worker=assets/WORKER.js 2>embed.err; then
    echo 'Accepted a wrongly cased --embed-text input' >&2
    return 1
  fi
  grep -Fq -- '--embed-text path case must match the filesystem' embed.err
)
compile_windows_fixture() {
  local source=$1
  shift
  "$repo/build/check/compiler/tower.exe" "$repo/scaffolding/$source.tower" --jobs 2 \
    --foundation "$repo/scaffolding/foundation.tower" "$@"
}
providers=(--providers "$repo/scaffolding/host/targets.tower")
finish() { # Waits for the started compilers. One failure fails the check.
  local pid result=0
  for pid in $(jobs -p); do wait "$pid" || result=1; done
  return "$result"
}
build_programs() {
  local sdk library name links=()
  local tests=scaffolding/tests/platform
  sdk="$TOWER_LLVM_ROOT/lib/llvm-mingw"
  if [[ -d $sdk ]]; then
    links+=(--link "$(cygpath -m "$repo/build/check/compiler/lib/kernel32.lib")")
    for library in user32 gdi32 ole32 shell32 dwmapi ucrt; do links+=(--link "$(cygpath -m "$sdk/lib$library.a")"); done
  else
    sdk=$(ls -d "/c/Program Files (x86)/Windows Kits/10/Lib"/*/um/x64 | sort -V | tail -n1) || return
    for library in kernel32 user32 gdi32 ole32 shell32 dwmapi; do links+=(--link "$(cygpath -m "$sdk/$library.lib")"); done
    links+=(--link "$(cygpath -m "$sdk/../../ucrt/x64/ucrt.lib")")
  fi
  mkdir -p build/check/programs
  links+=(--cc "$(cygpath -m "$TOWER_LLVM_ROOT/bin/clang.exe")")
  for name in gpu_device gpu_screen gpu_draw sprite; do
    compile_windows_fixture "tests/${name}_conformance" "${links[@]}" "${providers[@]}" -o "build/check/programs/${name}_conformance.exe" &
  done
  compile_windows_fixture tests/platform/desktop_programs "${links[@]}" "${providers[@]}" -o build/check/programs/desktop.exe &
  compile_windows_fixture tests/platform/programs "${links[@]}" --providers "$tests/scripted_targets.tower" -o build/check/programs/programs.exe &
  finish
}
# They open no visible window, play nothing and leave the user's clipboard alone.
run_programs() (
  cd build/check/programs || return
  run_platform_checks programs program files process requests closing window audio audio-policy audio-stress program-alert wide-products || return
  run_platform_checks desktop program window audio messages || return
  windows_vulkan gpu_device_conformance gpu_screen_conformance
)
run_platform_checks() { # PROGRAM NAME...
  local program=$1 name
  shift
  for name in "$@"; do
    rm -rf "$program-$name" && mkdir "$program-$name" &&
      (cd "$program-$name" && "../$program.exe" alone "$(cygpath -m "$PWD/../$program.exe")" "$name") || return
  done
}
windows_vulkan() {
  local script
  script=$(cygpath -w "$repo/playground/scripts/check-windows-vulkan.ps1") || return
  powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$script" "$@" || return
  # Exercise the fallback on GPU hosts too, with the very same binaries.
  if [[ -z ${TOWER_VULKAN:-} && ${TOWER_REQUIRE_GPU:-} != 1 ]]; then
    TOWER_VULKAN=software powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$script" "$@" || return
  fi
}
windows_drawing() (
  local entry source out=build/check/programs/shaders
  mkdir -p "$out" || return
  # The complete recipe generated and validated these modules for this
  # exact tree. A direct invocation can also assemble them with SPIRV-Tools.
  for entry in check_vertex check_fragment check_words check_image library_numbers library_scene sprite_vertex sprite_pixel; do
    if [[ -n ${TOWER_RECIPE_OUTPUT:-} ]]; then
      cp "build/jenkins-checks/shaders/$entry.spv" "$out/" || return
    else
      case $entry in
        check_*) source=tests/gpu_draw_shaders ;;
        library_*) source=tests/shader_entries/library_modules ;;
        sprite_*) source=library/graphics/sprite_shader ;;
      esac
      compile_windows_fixture "$source" --target vulkan1.1 --entry "$entry" -o "$out/$entry.spv" || return
    fi
  done
  cd build/check/programs || return
  windows_vulkan gpu_draw_conformance sprite_conformance
)
# The programs of build_pages.tower, which needs fork. Their files come from the check of the requests.
build_pages() {
  local name
  rm -rf build/pages
  mkdir -p build/pages
  for name in tests/{window,audio,requests,closing,gpu_device}_conformance tools/window_report tools/screen_picture; do
    compile_windows_fixture "$name" --no-optimize --target wasm32-unknown-unknown --webidl "${providers[@]}" \
      -o "build/pages/${name#*/}.wasm" &
  done
  finish || return
  compile_windows_fixture tools/program_page --interpret > build/pages/page.html &&
    cp -R 'build/check/programs/programs-requests/request content' build/pages/
}
js_bridge() {
  local name suspend='' tests=scaffolding/tests/js_bridge out=build/check/js_bridge
  mkdir -p "$out"
  # Node 24 suspends WebAssembly only with this option. Newer ones always can, and refuse it.
  node --experimental-wasm-jspi -e '' 2>/dev/null && suspend=--experimental-wasm-jspi
  for name in bridge_checks fiber_checks await_checks mixed_checks; do
    compile_windows_fixture "tests/js_bridge/$name" --target wasm32-unknown-unknown -o "$out/$name.wasm" || return
  done
  node "$tests/run.mjs" "$out/bridge_checks.wasm" && node "$tests/run.cjs" "$out/bridge_checks.wasm" &&
    node "$tests/await_run.mjs" "$out/await_checks.wasm" "$out/mixed_checks.wasm" &&
    node $suspend "$tests/fiber_run.mjs" "$out/fiber_checks.wasm" &&
    node "$tests/browsers.mjs" "$out/bridge_checks.wasm" "${TOWER_BROWSER_CHANNEL:-chromium}"
}
packages() {
  npm ci --prefer-offline --no-audit --no-fund --prefix playground || return
  # Chromium also supplies the pinned Vulkan loader and SwiftShader on Windows.
  (cd playground && npx playwright install chromium --only-shell) || return
}
browser() {
  node playground/scripts/check-browser.mjs "$@"
}
grammar() { npm ci --prefer-offline --no-audit --no-fund --prefix editors/tower && npm test --prefix editors/tower; }
unpacked() ( # The outputs of the recipe for another processor or system.
  archive=$(ls $1) && rm -rf build/check/unpacked && mkdir -p build/check/unpacked && tar -xzf "$archive" -C build/check/unpacked
)
mac_images() {
  local archive
  for archive in build/linux-linker/*/*.tar.gz; do
    unpacked "$archive" && bash playground/scripts/check-apple-linkers.sh "$(<build/check/unpacked/source-revision)" build/check/unpacked || return
  done
}
arm64_images() {
  unpacked 'build/jenkins-checks/hosted-elf-*.tar.gz' &&
    bash playground/scripts/check-hosted-elf.sh execute "$(git rev-parse HEAD)" build/check/unpacked
}

summary() {
  printf '%s%s: %d checks passed, %d left out. This is not the complete recipe.\n' "$platform" "${1:-}" "$passed" "${#left[@]}"
  (( ${#left[@]} == 0 )) || printf '  left out: %s\n' "${left[@]}"
}

if [[ $platform == windows-x64 ]]; then
  export TOWER_LLVM_ROOT=${TOWER_LLVM_ROOT:-$HOME/.cache/tower/llvm-19.1.1}
  TOWER_LLVM_ROOT=$(cygpath -u "$TOWER_LLVM_ROOT")
  export PATH="$TOWER_LLVM_ROOT/bin:$PATH"
  if [[ -z ${TOWER_BROWSER_CHANNEL:-} ]] && [[ -f '/c/Program Files/Google/Chrome/Application/chrome.exe' || -f "${LOCALAPPDATA:-}/Google/Chrome/Application/chrome.exe" ]]; then
    export TOWER_BROWSER_CHANNEL=chrome
  fi
fi
if [[ $part != --with-site ]]; then
  check 'editor grammar' grammar
  if [[ $platform == windows-x64 ]]; then
    check 'Playground packages' packages
    check 'compiler, built natively by bootstrap/windows-x64' windows_compiler
    check 'embedded text paths and spelling' windows_embedded_text
    check 'build of the platform programs' build_programs
    check 'platform programs and Vulkan device and screen' run_programs
    check 'JavaScript bridge in Node and the browser' js_bridge
    check 'build of the program pages' build_pages
  else
    leave_out 'compiler, platform programs, JavaScript bridge' "bootstrap/ has no compiler for $platform"
  fi
  if [[ $part == --without-site ]]; then summary ', checks without the site'; exit; fi
fi
if [[ $platform == windows-x64 ]]; then
  check 'Vulkan drawing and sprites' windows_drawing
fi
if [[ -f playground/dist/index.html ]]; then
  [[ $platform == windows-x64 ]] || check 'Playground packages' packages
  check "browser suite ($browsers), on the site of the complete recipe" browser --set "$browsers"
elif [[ -n ${TOWER_RECIPE_OUTPUT:-} ]]; then
  echo 'FAILED: the recipe left no site in playground/dist' >&2
  exit 1
else
  leave_out 'browser suite on the site' 'playground/dist is missing. The recipe in Docker builds it, see .githooks/pre-commit'
  if [[ $platform == windows-x64 ]]; then check 'program pages in the browser' browser --set full program-pages; fi
fi
case $platform in
  macos-*) if ls build/linux-linker/*/*.tar.gz >/dev/null 2>&1; then check 'Mach-O images linked on Linux' mac_images
    else leave_out 'Mach-O images linked on Linux' 'the complete recipe makes them'; fi ;;
  linux-arm64) if ls build/jenkins-checks/hosted-elf-*.tar.gz >/dev/null 2>&1; then check 'arm64 ELF images linked on x64' arm64_images
    else leave_out 'arm64 ELF images linked on x64' 'the complete recipe makes them'; fi ;;
esac
leave_out 'ASan and TSan lanes, WASI, reactors, Node suite, opcode differentials, linker and package handoffs' 'the complete recipe runs them on Linux x64'
if [[ $part == all ]]; then summary; else summary ', checks with the site'; fi
