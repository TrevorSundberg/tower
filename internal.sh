#!/usr/bin/env bash
# Complete Linux validation; also usable directly with the documented tools.
set -Eeu -o pipefail
release_failure() {
  printf 'Release failure (exit %d) in %s, %s:%s: %s\n' "$1" "${release_phase:-core checks}" "$2" "$3" "$4" >&2
}
trap 'release_failure "$?" "${BASH_SOURCE[0]}" "$LINENO" "$BASH_COMMAND"' ERR
repo="$(cd "$(dirname "$0")" && pwd)"
cd "$repo"
# An arm64 host runs this x64 recipe emulated, which is too slow for all of it.
reduced=false
# Only the tracked local monitor watches the stream for stalled tests.
# The normal Jenkins entry and --core keep the original ten-minute ceiling.
core_budget=595
if [[ "$*" == '--local-progress' && $# == 1 ]]; then
  core_budget=$((4 * 600 - 5))
  shift
fi
if [[ "$*" == '--set reduced' ]]; then reduced=true; shift 2; fi
if [[ "$*" == '--set full' ]]; then shift 2; fi
if (( $# > 1 )) || { (( $# == 1 )) && [[ $1 != --core ]]; }; then
  echo 'Usage: internal.sh [--core | --set full | --set reduced]' >&2
  exit 2
fi
started=$SECONDS
printf 'Starting native, ASan and TSan core checks\n'
# Verify the normal pin once. An explicit predecessor override still passes through.
bootstrap="$(timeout --kill-after=5s "${core_budget}s" bash playground/scripts/build-bootstrap.sh)" || {
  result=$?
  printf 'Core bootstrap verification failed in %ds (exit %d)\n' "$((SECONDS - started))" "$result" >&2
  exit "$result"
}
export TOWER_BOOTSTRAP_COMPILER="$bootstrap"
native="${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}"
if [[ $reduced == true ]]; then
  cat <<'LEFT_OUT'
Recipe set REDUCED, for hosts that emulate x64. Left out, 6 parts:
  ASan and TSan lanes: the sanitizers do not run in the emulator
  core language suite and bootstrap comparison: they compile the compiler again, too slow emulated
  WebAssembly reactors, site, Node and browser suites: LLVM for WebAssembly is too slow to build emulated
  WASI and opcode differentials: too slow emulated
  linker, Windows and Apple handoffs: only the complete recipe publishes them
  deployment check: there is no site
LEFT_OUT
  bash playground/scripts/check-core-lane.sh native-artifacts "${TOWER_BUILD_JOBS:-4}"
  python3 tests/test-precommit-gate.py
  printf 'Recipe set REDUCED passed in %ds. The complete recipe has NOT run on this tree.\n' "$((SECONDS - started))"
  exit 0
fi
budget="${TOWER_BUILD_JOBS:-4}"
if ! [[ $budget =~ ^[1-9][0-9]{0,8}$ ]]; then
  echo 'TOWER_BUILD_JOBS must be a positive integer' >&2
  exit 2
fi
# The native and reactor builds use separate CMake trees and can overlap.
early_reactors=false
core_jobs=$budget
if (( budget >= 12 )) && [[ ${1:-} != --core ]]; then
  host_cpus=$(node -p 'require("node:os").availableParallelism()')
  if (( host_cpus >= 9 )); then
    early_reactors=true
    core_jobs=$((budget - 4))
  fi
fi
lanes=3
if (( budget < lanes )); then lanes=$budget; fi
# A two-slot host starts both sanitizer builds together. At width three all
# modes start together. Each child owns a separate CMake tree.
order=(native address thread)
if (( lanes == 2 )); then order=(address thread native); fi
lane_args=()
for i in "${!order[@]}"; do
  jobs=$((core_jobs / lanes + (i < core_jobs % lanes)))
  lane_args+=("${order[i]}" "$jobs")
done
printf 'Core build jobs: %s=%s %s=%s %s=%s\n' "${lane_args[@]}"
# With two lanes the first returned slot starts native. With three, native
# has its own reservation from launch. Each sanitizer returns its grant once.
unset TOWER_CORE_CTEST_JOBS_FILE TOWER_RELEASE_CHECK_DIR
if (( lanes > 1 )) || [[ ${1:-} != --core ]]; then
  core_state=$(mktemp -d)
  trap 'rm -rf -- "$core_state"' EXIT
fi
if [[ ${1:-} != --core ]]; then export TOWER_RELEASE_CHECK_DIR="$core_state"; fi
if (( lanes > 1 )); then
  export TOWER_CORE_CTEST_JOBS_FILE="$core_state/jobs"
  available=0
  if (( lanes == 3 )); then available=${lane_args[1]}; fi
  printf '%d' "$available" >"$TOWER_CORE_CTEST_JOBS_FILE"
fi
# Include the preceding pin verification in the budget and allow five seconds
# for the whole process group to stop before enforcing the core ceiling.
remaining=$((core_budget - (SECONDS - started)))
if (( remaining < 1 )); then echo 'Core time budget exhausted during bootstrap verification' >&2; exit 124; fi
core_deadline=$(( $(date +%s) + remaining ))
run_core_lane() {
  local seconds=$((core_deadline - $(date +%s)))
  if (( seconds < 1 )); then echo "Core time budget exhausted before $1" >&2; return 124; fi
  timeout --kill-after=5s "${seconds}s" bash playground/scripts/check-core-lane.sh "$@"
}
check_core() {
  local start=$SECONDS
  if printf '%s\n' "$@" | timeout --kill-after=5s "${remaining}s" xargs -n 2 -P "$lanes" bash playground/scripts/check-core-lane.sh; then
    printf 'Native, ASan and TSan core checks passed in %ds (including builds)\n' "$((SECONDS - start))"
  else
    local result=$?
    printf 'Core checks failed in %ds (runner exit %d)\n' "$((SECONDS - start))" "$result" >&2
    return "$result"
  fi
}
if [[ $early_reactors == false ]]; then
  check_core "${lane_args[@]}"
  if [[ ${1:-} == --core ]]; then exit 0; fi
  unset TOWER_CORE_CTEST_JOBS_FILE
fi

# The native lanes report their joined time above. Keep the rest of the release
# visible in the Jenkins console even when it runs in a single Pipeline sh step.
release_phase=
phase_started=$SECONDS
release_phase_boundary() {
  local now=$SECONDS
  if [[ -n $release_phase ]]; then
    printf 'Release phase completed in %ds: %s\n' "$((now - phase_started))" "$release_phase"
  fi
  release_phase=${1:-}
  phase_started=$now
  if [[ -n $release_phase ]]; then
    printf 'Starting release phase: %s at %(%FT%TZ)T\n' "$release_phase" -1
  fi
}

release_phase_boundary 'WASI setup'
sdk="${WASI_SDK_PATH:-$HOME/.cache/tower/wasi-sdk/wasi-sdk-34.0-x86_64-linux}"
llvm_bin="$("${LLVM_CONFIG:-llvm-config-19}" --bindir)"
llvm_lib="$("${LLVM_CONFIG:-llvm-config-19}" --libdir)"
bash playground/scripts/setup-wasi.sh
release_phase_boundary
check_bootstrap() {
  release_phase_boundary 'bootstrap comparison'
  (cd "$core_state" && sha256sum verify_release | cmp - verify_release.sha256) || {
    echo 'Release verifier failed its same-build checksum before bootstrap comparison' >&2
    exit 1
  }
  "$core_state/verify_release" --compare "$bootstrap" "$native/tower" "$repo/scaffolding" "$native" "$llvm_bin/llvm-nm" "$repo/build/bootstrap-check" --jobs "$1"
  release_phase_boundary
}
# Site preparation and native platform packaging write to independent build directories.
check_linkers() {
  local native_sha reactor_sha
  native_sha=$(sha256sum "$native/tower")
  IFS= read -r reactor_sha < "$core_state/ide.sha256"
  release_phase_boundary 'linker handoffs'
  bash playground/scripts/check-linux-linkers.sh --accepted "${native_sha%% *}" "$reactor_sha" "$core_state/ide.wasm"
  release_phase_boundary
  # The parallel linker lane already waits for the installed native tools.
  # Its private ELF images can be verified while language fixtures run.
  if [[ $early_reactors == true ]]; then TOWER_BUILD_JOBS=$((budget >= 14 ? 4 : 2)) check_hosted_elf; fi
}
prepare_threaded_reactor() {
  release_phase_boundary 'threaded reactor'
  TOWER_WORK_TESTS=ON bash playground/scripts/build-threads.sh
  release_phase_boundary
}
prepare_ide() {
  release_phase_boundary 'IDE reactor'
  bash playground/scripts/build-wasm.sh --ide-test-only
  cp build/browser-wasi/tower.wasm "$core_state/ide.wasm"
  sha256sum "$core_state/ide.wasm" | cut -d' ' -f1 > "$core_state/ide.sha256"
  release_phase_boundary
}
install_playground_packages() {
  release_phase_boundary 'locked Playground packages'
  npm ci --prefer-offline --prefix playground
  release_phase_boundary
}
check_ide() {
  release_phase_boundary 'IDE reactor tests'
  TOWER_TEST_WASM="$core_state/ide.wasm" npm run test:ide --prefix playground -- "$core_state/ide.wasm"
  # Hook fixtures have private Git repositories. Site packaging needs only the npm step here.
  release_phase_boundary 'commit hook checks'
  python3 tests/test-precommit-gate.py
  release_phase_boundary
}
prepare_reactors() {
  if [[ $early_reactors == false ]]; then
    prepare_ide
    install_playground_packages
    check_ide
    check_linkers
  fi
  # The compiler project and the static site both consume build/browser-wasi.
  release_phase_boundary 'portable reactor'
  bash playground/scripts/build-wasm.sh --with-llvm -DTOWER_IDE_TESTS=OFF
  if [[ $early_reactors == false ]]; then
    prepare_threaded_reactor
    release_phase_boundary 'LLVM reactors and compiler packaging'
    TOWER_BROWSER_CROSS=ON bash playground/scripts/build-llvm.sh
  fi
  release_phase_boundary
}
prepare_site_inputs() {
  local tools packager
  if [[ $early_reactors == true ]]; then
    local -x TOWER_TOOLS_BUILD="${TOWER_TOOLS_BUILD:-$HOME/.cache/tower/tools}-site"
  else
    prepare_reactors
  fi
  release_phase_boundary 'site target packs'
  tools="$(bash playground/scripts/build-bootstrap.sh --tools package_targets)"
  "$tools/package_targets" "$repo/build/native/share/tower" "$repo/scaffolding/targets" "$llvm_bin/clang" "$repo/build/targets" "$repo/build/native/tower"
  release_phase_boundary 'browser installation'
  (cd playground && npx playwright install chromium)
  # The site build and the isolated packaging test run the same host program on
  # different inputs. Compile that program once for this frozen checkout.
  packager=${TOWER_PLAYGROUND_ASSET_PACKAGER:-}
  if [[ -z $packager ]]; then
    tools="$(bash playground/scripts/build-bootstrap.sh --tools package_playground_assets)"
    packager="$tools/package_playground_assets"
  fi
  printf '%s\n' "$packager" > "$core_state/asset-packager"
  release_phase_boundary
}
package_site() {
  local packager
  IFS= read -r packager < "$core_state/asset-packager"
  release_phase_boundary 'site packaging'
  # The installed CLI packages browser output offline with the same SDK
  # writer and runtime as tower. Ship it with its matching target pack.
  "$native/tower" distribution/browser.tower --foundation "$repo/scaffolding/foundation.tower" \
    --target wasm32-unknown-unknown --jobs 1 --no-tower-imports --cc "$llvm_bin/clang" \
    --embed-text bridge=scaffolding/library/js/bridge.mjs --embed-text awaits=scaffolding/library/js/await.mjs \
    -o "$repo/build/targets/browser.wasm"
  TOWER_PLAYGROUND_ASSET_PACKAGER="$packager" TOWER_REQUIRE_THREADS=1 TOWER_REQUIRE_BACKENDS=1 npm run build --prefix playground
  release_phase_boundary
}
# Tower programs built as web pages, for program-pages.spec.mjs in the browser suite.
build_program_pages() {
  release_phase_boundary 'program pages'
  mkdir -p build
  "$native/tower" scaffolding/tests/pages/build_pages.tower --foundation scaffolding/foundation.tower \
    --providers scaffolding/host/targets.tower -o build/build-pages
  TOWERC="$native/tower" build/build-pages
  release_phase_boundary
}
check_browser_release() {
  release_phase_boundary 'Playwright'
  bash playground/scripts/check-release-browser.sh --reporter=list
  release_phase_boundary
}
check_deployment() {
  release_phase_boundary 'deployment verification'
  npm run test:deployment --prefix playground
  release_phase_boundary
}
# The CLI and device checks read the finished site and use private outputs.
check_cli() (
  release_phase_boundary 'Tower release CLI'
  "$native/tower" --test "$repo/scaffolding/library/browser_output_test.tower" --test-suffix _ci_test.tower --jobs 1
  "$native/tower" --test "$repo/scaffolding/library/javascript_package_test.tower" --test-suffix _ci_test.tower --jobs 1
  "$native/tower" distribution/package.tower --library --emit object -o "$core_state/package.o"
  "$native/tower" --link-executable "$core_state/package.o" "$native/guest-host-library.o" -o "$core_state/tower-package"
  "$core_state/tower-package" "$native/tower" "$sdk/bin/wasm-ld" "$repo/playground/dist" "$core_state/cli" "$(git rev-parse HEAD)"
  release_phase_boundary
)
check_devices() (
  release_phase_boundary 'linked WebGPU entries'
  mkdir -p build/webgpu-entries build/js-bridge
  make -C build/webgpu-entries -f "$repo/scaffolding/tests/webgpu/linked_entries/Makefile" TOWERC="$native/tower" check
  release_phase_boundary 'JavaScript bridge'
  make -C build/js-bridge -f "$repo/scaffolding/tests/js_bridge/Makefile" TOWERC="$native/tower" check
  release_phase_boundary 'atlas receiver on SwiftShader'
  atlas="$repo/scaffolding/examples/shader_compute/atlas_mip"
  chromium=$(cd "$repo/playground" && node -p 'require("node:path").dirname(require("playwright").chromium.executablePath())')
  export TOWERC="$native/tower" SDK=/usr TOWER_LLVM_ROOT="$(dirname "$llvm_bin")"
  export VULKAN_LOADER="$chromium/libvulkan.so.1" VK_DRIVER_FILES="$chromium/vk_swiftshader_icd.json"
  export VK_ICD_FILENAMES="$VK_DRIVER_FILES" LD_LIBRARY_PATH="$chromium${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  unset TOWER_SHADER_RESOURCES ATLAS_EDIT
  bash "$atlas/build.sh" "$core_state/atlas-shader" vulkan
  bash "$atlas/device.sh" "$core_state/atlas-shader" "$core_state/atlas-device" native
  release_phase_boundary 'offscreen drawing and sprites on SwiftShader'
  # Use the same six validated modules on Linux and Windows. Build in this
  # run's private directory so a missing output cannot reuse an earlier one.
  local work="$core_state/offscreen" source entry program
  mkdir -p "$work/shaders"
  for entry in check_vertex check_fragment check_words check_image sprite_vertex sprite_pixel; do
    case $entry in
      check_*) source=tests/gpu_draw_shaders ;;
      sprite_*) source=library/graphics/sprite_shader ;;
    esac
    "$native/tower" "$repo/scaffolding/$source.tower" --foundation "$repo/scaffolding/foundation.tower" \
      --target vulkan1.1 --entry "$entry" -o "$work/shaders/$entry.spv"
    spirv-val --target-env vulkan1.1 "$work/shaders/$entry.spv"
  done
  # tower-platform-compile built both checks in this run. They load shaders
  # beside the executable, so run a private copy against the modules above.
  install -m 700 "$native/platform-tests/programs" "$work/programs"
  for program in gpu-draw sprites; do
    (cd "$work" && timeout 120 ./programs "$program" 2>&1 | tee "$program.log")
    grep -Fxq 'CPU (software)' "$work/$program.log"
  done
  grep -Fxq 'PASS GPU drawing' "$work/gpu-draw.log"
  grep -Fxq 'PASS sprites' "$work/sprites.log"
  install -Dm644 -t "$repo/build/jenkins-checks/shaders" "$work/shaders/"*.spv
  release_phase_boundary
)
check_wasi() {
  local tools="${TOWER_TOOLS_BUILD:-$HOME/.cache/tower/tools}/bin"
  release_phase_boundary 'WASI tests'
  if [[ $early_reactors == true ]]; then
    tools="$(TOWER_TOOLS_BUILD="${TOWER_TOOLS_BUILD:-$HOME/.cache/tower/tools}-wasi" bash playground/scripts/build-bootstrap.sh --tools check_core)"
  fi
  "$tools/check_core" wasi "$repo" "${TOWER_HOST_WASI_TEST_BUILD:-$HOME/.cache/tower/host-wasi-tests}" "$bootstrap" "$sdk"
  release_phase_boundary
}
check_opcode_targets() {
  local target configured="$core_state/opcode-fixture-project"
  release_phase_boundary 'temporal opcode fixture compiler'
  PATH="$llvm_bin:$PATH" "$native/tower" scaffolding/tests/native_opcodes/configured/project.tower --target x86_64-pc-linux-gnu --cc clang -o "$configured"
  for target in x86_64-pc-linux-gnu wasm32-unknown-unknown; do
    release_phase_boundary "temporal opcode differential tests for $target"
    TOWER_BUILD_JOBS="$recorder_jobs" PATH="$llvm_bin:$PATH" WASI_LIBC="$sdk/share/wasi-sysroot/lib/wasm32-wasip1/libc.a" \
      nice -n 5 bash scaffolding/tests/native_opcodes/run.sh "$native/tower" "$repo/build/native-opcodes/$target" "$target" "$configured" --time-after-join
  done
  release_phase_boundary
}
check_generic_targets() {
  local target
  for target in x86_64-pc-linux-gnu wasm32-unknown-unknown; do
    release_phase_boundary "generic temporal opcode differential and interval tests for $target"
    TOWER_BUILD_JOBS="$((budget < 4 ? budget : 4))" PATH="$llvm_bin:$PATH" WASI_LIBC="$sdk/share/wasi-sysroot/lib/wasm32-wasip1/libc.a" \
      bash scaffolding/tests/native_generic/run.sh "$native/tower" "$repo/build/native-generic/$target" "$target"
  done
  release_phase_boundary
}
check_platforms() {
  release_phase_boundary "language checks${1:+ $1}"
  bash playground/scripts/check-language-ci.sh "$@"
  release_phase_boundary
  if [[ $early_reactors == false ]]; then check_hosted_elf; check_wasi; check_package_handoffs; fi
}
check_hosted_elf() {
  local revision ci_output
  release_phase_boundary 'hosted ELF'
  revision=$(git rev-parse --verify HEAD)
  ci_output="$repo/build/jenkins-checks"
  mkdir -p "$ci_output"
  (
    stage=$(mktemp -d "$ci_output/.link-checks.XXXXXXXX")
    trap 'rm -rf -- "$stage"' EXIT
    bash playground/scripts/check-hosted-elf.sh link "$revision" "$stage/images"
    bash playground/scripts/check-hosted-elf.sh execute "$revision" "$stage/images"
    artifact="hosted-elf-$revision.tar.gz"
    tar -czf "$stage/$artifact" -C "$stage/images" x64 arm64
    (cd "$stage" && sha256sum "$artifact" > "$artifact.sha256")
    mv "$stage/$artifact" "$stage/$artifact.sha256" "$ci_output/"
    (cd "$ci_output" && sha256sum --check "$artifact.sha256")
  )

  release_phase_boundary
}
check_package_handoffs() {
  release_phase_boundary 'Windows and Apple package handoffs'
  bash playground/scripts/check-platform-handoffs.sh
  release_phase_boundary
}
check_native_link() {
  release_phase_boundary 'native link checks'
  (cd build/linking && "$native/tower-driver-tests" --linking "$native/tower" "$repo/scaffolding" \
    "$llvm_bin/clang" "$llvm_bin/llvm-ar" "$sdk/bin/wasm-ld" "$repo/build/linking/wasm-fixture.a" "$llvm_lib/libLLVM.so")
  release_phase_boundary
}
check_target_links() {
  release_phase_boundary 'target link checks'
  mkdir -p build/target-checks
  (cd build/target-checks && "$native/tower-driver-tests" --target-packs "$native/tower" "$repo/scaffolding" "$llvm_bin" "$repo/build/targets")
  (cd build/linking && "$native/tower-driver-tests" --windows-linking "$native/tower" "$repo/scaffolding" \
    "$llvm_bin/clang" "$llvm_bin/llvm-ar" "$llvm_bin/lld-link" "${TOWER_KERNEL32:-$repo/build/targets/kernel32.lib}")
  release_phase_boundary
}
check_node_exports() {
  local packager
  IFS= read -r packager < "$core_state/asset-packager"
  [[ -x "$packager" ]]
  if [[ ${browser_dep:-} != node-exports ]]; then
    check_native_link
    check_target_links
  fi
  release_phase_boundary 'Node tests'
  if [[ -n ${verification_cpus:-} ]]; then
    TOWER_PLAYGROUND_ASSET_PACKAGER="$packager" TOWER_REQUIRE_THREADS=1 nice -n 1 taskset -c "$verification_cpus" npm run test:node --prefix playground
  else
    TOWER_PLAYGROUND_ASSET_PACKAGER="$packager" TOWER_REQUIRE_THREADS=1 npm run test:node --prefix playground
  fi
  release_phase_boundary 'browser exports'
  (cd build/cross && "$native/tower-driver-tests" --browser-exports "$(command -v qemu-aarch64 || true)")
  release_phase_boundary
}
export recorder_jobs=1
export target_compile_jobs=1
if (( budget >= 12 )); then
  # Bound Node worker discovery on machines whose CPU quota is smaller than their affinity mask.
  # Leave room for Chromium and both platform packaging workers.
  comparison_deps=
  site_deps=
  core_dep=
  release_lanes=3
  comparison_jobs=4
  node_jobs=5
  node_deps="site comparison"
  release_goals=(platforms deployment node-exports opcode-targets generic-targets)
  browser_dep=comparison
  if [[ $early_reactors == true ]]; then
    # Leave a release lane for site packaging as soon as its reactors are built.
    # Comparison and platform handoffs can still overlap the browser suite.
    # Let site preparation use the first free release slot. The browser
    # suite runs longest, and none of these verification lanes feeds it.
    comparison_deps=site
    comparison_jobs=2
    # Installing Chromium and preparing the native target packs consume the
    # locked packages and native resources. The site itself also needs the
    # compiler project and threaded reactor.
    site_deps='packages native-inputs'
    # Platform and Intgine checks use the finished native tools. The sanitizer
    # and core language suites run in separate build trees.
    core_dep=native-check
    # Native inputs include the driver that creates the Node link fixtures.
    # None of those fixtures are produced by CTest or the sanitizer lanes.
    node_jobs=6
    node_deps='site-inputs compiler-project script-image threaded'
    # Keep the browser and handoffs ahead of both differential suites.
    # The recorder only needs native inputs.
    release_goals=(reactors deployment native-language handoffs core opcode-targets node-exports platforms generic-targets ide-tests)
    browser_dep=
    # The Node compiler matrices and Chromium first-edit tests together
    # exceeded 20 GiB before counting the native lanes and the host.
    memory_bytes=$(node -p 'Math.min(require("node:os").totalmem(), process.constrainedMemory() || Infinity)')
    # On large hosts, let the independent opcode and bootstrap builds start
    # while the suites run. With six slots they waited up to 693 s to start.
    release_lanes=$((host_cpus >= 24 && budget >= 14 && memory_bytes >= 48 * 1024 ** 3 ? 8 : 6))
    if (( memory_bytes < 32 * 1024 ** 3 )); then
      echo "Running browser checks after Node exports ($memory_bytes bytes available to the build host)"
      browser_dep=node-exports
    elif (( release_lanes == 6 )); then
      # Leave the site boundary's first slots to the browser, handoffs
      # and Node. The recorder can already use native inputs.
      node_deps=site
    fi
    # One recorder compiler peaked at 1.2 GiB. Allow three on hosts
    # with room for the concurrent lanes, at lower priority than core
    # tests. The native and Wasm matrices still run one after the other.
    if (( memory_bytes >= 20 * 1024 ** 3 )); then recorder_jobs=3; fi
    # A cold WASI build can hold the slot needed by platform tests.
    if (( memory_bytes >= 32 * 1024 ** 3 )); then target_compile_jobs=$recorder_jobs; fi
  fi
  verification_cpus=$(python3 -c 'import os,sys; print(",".join(map(str, sorted(os.sched_getaffinity(0))[:int(sys.argv[1])])))' "$node_jobs")
  export verification_cpus repo sdk llvm_bin llvm_lib native core_state bootstrap budget early_reactors lanes remaining core_deadline core_budget
  if (( release_lanes == 8 )); then
    # Start both device and CLI checks before linkers can take their slots.
    release_goals+=(devices cli linkers wasi comparison language-projects)
  else
    if [[ $early_reactors == true ]]; then release_goals+=(linkers wasi comparison); fi
    release_goals+=(devices cli)
  fi
  export -f run_core_lane check_cli check_devices check_hosted_elf check_deployment
  export -f check_core prepare_ide install_playground_packages check_ide prepare_reactors prepare_threaded_reactor check_linkers check_bootstrap prepare_site_inputs package_site check_wasi build_program_pages check_browser_release check_platforms check_opcode_targets check_generic_targets check_package_handoffs check_native_link check_target_links check_node_exports release_phase_boundary release_failure
  export release_phase phase_started
  # GNU timeout owns a separate process group. Forward a signal addressed to
  # this script as well as one sent to the enclosing Jenkins process group.
  release_pid=
  release_signal=0
  stop_release() {
    release_signal=$1
    if [[ -n $release_pid ]]; then
      trap '' HUP INT TERM
      kill -TERM "$release_pid" 2>/dev/null || :
      wait "$release_pid" || :
      kill -KILL -- "-$release_pid" 2>/dev/null || :
      exit "$release_signal"
    fi
  }
  trap 'stop_release 129' HUP
  trap 'stop_release 130' INT
  trap 'stop_release 143' TERM
  # Browser checks read the packaged site. Node builds its own
  # packaging fixture from the tested native tools and target packs.
  TOWER_BUILD_JOBS=$((budget - 1)) MAKEFLAGS= MFLAGS= MAKELEVEL=0 \
    timeout --kill-after=5s 0 make -rR -j"$release_lanes" -f - "${release_goals[@]}" release_lanes="$release_lanes" browser_dep="$browser_dep" comparison_deps="$comparison_deps" comparison_jobs="$comparison_jobs" native_jobs="${lane_args[1]}" address_jobs="${lane_args[3]}" thread_jobs="${lane_args[5]}" site_deps="$site_deps" core_dep="$core_dep" node_jobs="$node_jobs" node_deps="$node_deps" <<'MAKE' &
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.PHONY: native-inputs native-check native-language address thread core packages ide ide-tests reactors llvm-reactors compiler-project script-image threaded wasi comparison site-inputs site program-pages platforms opcode-targets generic-targets handoffs browser node-exports linkers
packages:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; install_playground_packages
native-inputs:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; run_core_lane native-inputs $(native_jobs)
native-check: native-inputs
	@unset MAKEFLAGS MFLAGS MAKELEVEL; run_core_lane native-artifacts $(native_jobs)
native-language:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; TOWER_TOOLS_BUILD="$${TOWER_TOOLS_BUILD:-$$HOME/.cache/tower/tools}-language" run_core_lane native-language 2
address thread:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; run_core_lane $@ $($@_jobs)
core: native-check native-language address thread
	@echo "Native, ASan and TSan core checks passed in $$(( $$(date +%s) - core_deadline + core_budget ))s (including builds)"
ide:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" ide "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_TOOLS_BUILD="$${TOWER_TOOLS_BUILD:-$$HOME/.cache/tower/tools}-reactors" TOWER_BUILD_JOBS=3 prepare_ide
# Node can start with its own packaging fixture while the site builds.
# Give it the slot previously held by the shorter IDE tests. The IDE
# tests use the frozen image. Wait for the core join so they cannot take
# the native slot before the longer language checks become eligible.
ide-tests: reactors | $(if $(strip $(site_deps)),site core)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" ide-tests "$$LINENO" "$$BASH_COMMAND"' ERR; check_ide
reactors: ide packages
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" reactors "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_TOOLS_BUILD="$${TOWER_TOOLS_BUILD:-$$HOME/.cache/tower/tools}-reactors" TOWER_BUILD_JOBS=3 prepare_reactors
llvm-reactors:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" llvm-reactors "$$LINENO" "$$BASH_COMMAND"' ERR; release_phase_boundary 'LLVM reactors'; TOWER_TOOLS_BUILD="$${TOWER_TOOLS_BUILD:-$$HOME/.cache/tower/tools}-reactors" TOWER_BROWSER_CROSS=ON TOWER_BUILD_JOBS=$$((budget >= 12 ? budget - 6 : 4)) bash playground/scripts/build-llvm.sh --reactors-only; release_phase_boundary
compiler-project: llvm-reactors reactors
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" compiler-project "$$LINENO" "$$BASH_COMMAND"' ERR; release_phase_boundary 'compiler project packaging'; TOWER_TOOLS_BUILD="$${TOWER_TOOLS_BUILD:-$$HOME/.cache/tower/tools}-reactors" TOWER_BROWSER_CROSS=ON TOWER_BUILD_JOBS=$$((budget >= 12 ? budget - 6 : 4)) bash playground/scripts/build-llvm.sh --project-only; release_phase_boundary
script-image: llvm-reactors reactors
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" script-image "$$LINENO" "$$BASH_COMMAND"' ERR; release_phase_boundary 'script image'; bash playground/scripts/build-llvm.sh --script-only; release_phase_boundary
threaded:
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" threaded "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=2 prepare_threaded_reactor
# WASI can reuse the page build's slot during packaging. On hosts where
# Chromium waits for Node, reserve that slot for Node's link checks.
wasi: $(if $(filter node-exports,$(browser_dep)),site,program-pages)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" wasi "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS="$$target_compile_jobs" check_wasi
# With six slots and independent browser checks, let Chromium start
# during WASI. Keep the generic suite from taking a slot while the
# browser waits for program pages. Comparison can use a later slot.
ifeq ($(release_lanes),6)
ifeq ($(browser_dep),)
generic-targets: | program-pages
comparison: | wasi
endif
endif
comparison: $(comparison_deps)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" comparison "$$LINENO" "$$BASH_COMMAND"' ERR; check_bootstrap $(comparison_jobs)
site-inputs: $(site_deps)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" site "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=$$((budget - 6)) prepare_site_inputs
site: site-inputs $(if $(strip $(site_deps)),compiler-project script-image threaded)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" site "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=$$((budget - 6)) package_site
opcode-targets: $(if $(strip $(site_deps)),native-inputs)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" opcode-targets "$$LINENO" "$$BASH_COMMAND"' ERR; check_opcode_targets
generic-targets: $(if $(strip $(site_deps)),site)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" generic-targets "$$LINENO" "$$BASH_COMMAND"' ERR; check_generic_targets
# Large hosts can start the standalone checks with the four jobs returned
# by generic-targets. The selected tests run in their original slot.
ifeq ($(release_lanes),8)
.PHONY: language-projects
language-projects: native-check generic-targets
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" $@ "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=4 check_platforms --standalone
endif
platforms: $(core_dep)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" platforms "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=$$((budget >= 14 ? 4 : 2)) check_platforms $(if $(filter 8,$(release_lanes)),--selected)
# Windows consumes tower, runtime_bind and the differential driver from the
# native build. Apple uses private source checkouts and neither reads the site.
handoffs: site
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" handoffs "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=2 check_package_handoffs
# The browser needs both the site and the shorter page builds. Run the
# latter alongside site packaging after its compiler inputs are ready.
program-pages: $(if $(strip $(site_deps)),native-inputs) | $(if $(strip $(site_deps)),compiler-project script-image)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" program-pages "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=3 build_program_pages
browser: site program-pages $(browser_dep)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" browser "$$LINENO" "$$BASH_COMMAND"' ERR; check_browser_release
# Reuse the browser slot for the local server and its Chromium profiles.
# They read the packaged site and write only to build/deployment-verification.
.PHONY: deployment
deployment: browser
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" deployment "$$LINENO" "$$BASH_COMMAND"' ERR; check_deployment
# On small hosts Chromium waits for Node. Prepare the Wasm link fixture
# while installing the site inputs. The Windows checks reuse its capture
# directory and need the target packs, but Node does not consume them.
ifeq ($(browser_dep),node-exports)
.PHONY: node-link-fixture target-link-checks
node-link-fixture: native-inputs | compiler-project script-image
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" node-link-fixture "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=$(node_jobs) check_native_link
node-exports: node-link-fixture
program-pages: | site
target-link-checks: site-inputs node-link-fixture
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" target-link-checks "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=$(node_jobs) check_target_links
handoffs: | target-link-checks
endif
node-exports: $(node_deps)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" node "$$LINENO" "$$BASH_COMMAND"' ERR; TOWER_BUILD_JOBS=$(node_jobs) check_node_exports; : > "$${core_state}/node-exports.$(node_jobs)"
# When Chromium waits for Node, let the remaining verification jobs
# follow language checks so they cannot claim the browser's slot.
linkers devices cli: | $(if $(filter node-exports,$(browser_dep)),platforms)
linkers: site core
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" linkers "$$LINENO" "$$BASH_COMMAND"' ERR; check_linkers
.PHONY: devices cli
# Let Make revisit platforms after native-check finishes. Otherwise devices
# can take the available slot before Make reaches the core join.
devices cli: site | $(if $(core_dep),core)
	@unset MAKEFLAGS MFLAGS MAKELEVEL; set -E; trap 'release_failure "$$?" $@ "$$LINENO" "$$BASH_COMMAND"' ERR; check_$@
MAKE
  release_pid=$!
  if (( release_signal )); then stop_release "$release_signal"; fi
  wait "$release_pid"
  trap - HUP INT TERM
else
  export TOWER_BUILD_JOBS="$budget"
  check_bootstrap "$budget"
  prepare_site_inputs
  package_site
  check_platforms
  check_opcode_targets
  check_generic_targets
  check_node_exports
  build_program_pages
  check_browser_release
  check_cli
  check_devices
fi
# Both the per-edit and cached-load limits need the parallel build to drain.
release_phase_boundary 'temporal compiler splice timings'
TOWER_SPLICE_TESTS="$repo/build/native-opcodes" "$core_state/opcode-fixture-project"
release_phase_boundary
if (( budget < 12 )); then check_deployment; fi
printf 'Linux build and local deployment validation passed. Website: playground/dist/\n'
