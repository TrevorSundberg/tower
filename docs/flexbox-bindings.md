# Verifying the Yoga binding cases

Use the [Linux setup and Tower comparison commands](flexbox.md#reproduction-on-linux-x64)
first. Run the following blocks in Bash from the read-only Yoga checkout
with the same absolute `base` and `out` variables. Use a fresh output
directory. All dependencies and build products stay outside the checkout.
The reference revision is `d2023f775376c1e8bf7895983a0f2d34052d22c1`.

[The Tower runner](../scaffolding/tests/flexbox/bindings.tower) reads
the generated test data directly. It checks the named child relationships,
indices, style values, configuration, text and the two direction passes.
Each test gets its own tree and oracle. Java changes the root style and
uses that direction as owner direction. JavaScript supplies owner direction
alone. Both original text helpers count UTF-16 units. U+200B occupies one
advance in these suites, so the comparison uses one non-space byte for
that character in the C++ test font. Other non-ASCII characters would
require extending the reader.

The generated suites cover 235 files apiece. Neither has the C++ grid
files for automatic flow, automatic repetition, intrinsic tracks, lanes
or template areas. Both contain the display-contents case without HTML.
The reader checks field names, node identity and the recorded values,
including the sign of a JavaScript zero. It rejects unknown data formats.
The ignored case has an extra live comparison and no credited assertions.

## OpenJDK and JNI

This uses the original Kotlin and Java tests, one JNI node factory and
the original native sources on Debian 12 x64. The compiler flags adapt
the JNI type names to OpenJDK. The run does not exercise Android. Use
Kotlin 2.1.20, SoLoader 0.12.1 and JUnit Platform 1.11.4 with its Vintage
engine. The standalone console includes JUnit 4.

```sh
set -euo pipefail
yoga="$PWD"
revision=d2023f775376c1e8bf7895983a0f2d34052d22c1
test "$(git rev-parse HEAD)" = "$revision"
test -z "$(git status --porcelain)"
jdk=/usr/lib/jvm/java-17-openjdk-amd64/include
work="$out/reference-jvm"
mkdir -p "$work/maven" "$work/classes"
(
  cd "$work/maven"
  function flexbox_maven_artifact() {
    local path="$1" version="$2" extension="${3-jar}"
    local file="${path##*/}-$version.$extension"
    curl -fsSL --retry 2 "https://repo.maven.apache.org/maven2/$path/$version/$file" -o "$file"
    sha256sum "$file"
  }
  for name in kotlin-compiler-embeddable kotlin-stdlib kotlin-script-runtime kotlin-daemon-embeddable; do
    flexbox_maven_artifact "org/jetbrains/kotlin/$name" 2.1.20
  done
  flexbox_maven_artifact org/jetbrains/kotlin/kotlin-reflect 1.6.10
  flexbox_maven_artifact org/jetbrains/kotlinx/kotlinx-coroutines-core-jvm 1.8.0
  flexbox_maven_artifact org/jetbrains/intellij/deps/trove4j 1.0.20200330
  flexbox_maven_artifact org/jetbrains/annotations 13.0
  flexbox_maven_artifact org/junit/platform/junit-platform-console-standalone 1.11.4
  flexbox_maven_artifact com/facebook/soloader/soloader 0.12.1 aar
  unzip -p soloader-0.12.1.aar classes.jar >loader-classes.jar
  flexbox_maven_artifact com/facebook/soloader/annotation 0.12.1
  flexbox_maven_artifact com/facebook/soloader/nativeloader 0.12.1
) > "$out/jvm-fetch.log"
(
  cd "$work"
  cmake -S "$yoga/java" -B native -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER=/usr/bin/gcc -DCMAKE_CXX_COMPILER=/usr/bin/g++ -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DCMAKE_CXX_FLAGS="-include cstdint -I$jdk -I$jdk/linux -DJNINativeInterface=JNINativeInterface_ -DJNIInvokeInterface=JNIInvokeInterface_ -Wno-error=write-strings"
  cmake --build native --parallel 6
  cp=$(printf '%s:' "$work"/maven/*.jar)
  java -cp "$cp" org.jetbrains.kotlin.cli.jvm.K2JVMCompiler -no-stdlib -no-reflect -jvm-target 17 \
    -cp "$cp" -d classes "$yoga/java/com" "$yoga/java/tests/com"
  javac --release 17 -proc:none -cp "classes:$cp" -d classes "$yoga"/java/tests/generated/com/facebook/yoga/*.java
  cp=$(printf '%s:' "$work"/maven/{kotlin-stdlib*,loader-classes,annotation*,nativeloader*,junit*}.jar)
  java -Djava.library.path="$work/native" -cp "classes:$cp" org.junit.platform.console.ConsoleLauncher execute \
    --include-engine junit-vintage --scan-class-path=classes --include-classname='.*' \
    --reports-dir="$out/junit" --details=summary --disable-ansi-colors --fail-if-no-tests
)
```

Expect 1,215 registrations including 120 Kotlin tests, 1,214 passes and
one ignored generated test. A baseline exception test can print a
diagnostic about NaN. Check the terminal counts and report.

## JavaScript and WebAssembly

Use Node 22.23.5, Yarn 1.22.22, CMake, Ninja and Emscripten 4.0.23.
The upstream CMake target writes into its source directory. Build from
an archive of the pinned inputs, including the website helper used by
the playground test.

```sh
work="$out/reference-js"
mkdir "$work"
git archive "$revision" package.json yarn.lock javascript yoga cmake website/src/components/FlexStyle.ts |
  tar -xf - -C "$work"
(
  cd "$work"
  YARN_CACHE_FOLDER="$work/yarn-cache" yarn install --frozen-lockfile --ignore-scripts --non-interactive
  git clone --branch 4.0.23 --depth 1 https://github.com/emscripten-core/emsdk.git emsdk
  test "$(git -C emsdk rev-parse HEAD)" = c0bb220cb6e6f4e0fabb6f6db9efd53390ef5e56
  (cd emsdk && ./emsdk install 4.0.23 && ./emsdk activate 4.0.23)
  cd javascript
  export PATH="$work/emsdk/upstream/emscripten:$PATH" EM_CONFIG="$work/emsdk/.emscripten"
  emcmake cmake -S . -B build -G Ninja
  cmake --build build --parallel 6
  node --experimental-vm-modules ../node_modules/jest/bin/jest.js --config jest.config.js \
    --runInBand --json --outputFile="$out/jest.json" --cacheDirectory "$work/jest-cache"
)
```

Expect 1,136 registrations, 1,135 passes and one skip. Four of these
registrations are benchmarks exposed to Jest as ordinary tests. These
results establish their execution only. They provide no timing comparison.

## Fixture generator

Use the same Node installation and frozen dependencies as for Jest.
Run the three original generator cases on the pinned source in a
separate directory. The Tower companion reads the grid declarations
from the read-only checkout and checks accepted placements and track
limits as well as rejected input.

```sh
mkdir "$out/generator"
git archive "$revision" gentest | tar -xf - -C "$out/generator"
ln -s "$out/reference-js/node_modules" "$out/generator/node_modules"
(
  cd "$out/generator/gentest"
  node --disable-warning=ExperimentalWarning --loader=babel-register-esm \
    --test --test-reporter=tap src/CssToYoga.test.ts > "$out/gentest.tap"
)
```

## Tower host checks

Run in Bash from the Yoga checkout with the same `out`, `tc` and host
object used for the comparison programs. The checked error, logger,
Node error and Java error tests run independently of the reference
library. Four load Kotlin classes from the preceding JVM build. The
generator calls the original TypeScript parser and emitter. Use Linux
x64 with OpenJDK 17 and Node 22.23.5. The Node-API error check creates
JavaScript arrays, calls a track setter and catches nested minmax errors.
The layout comparison loads Yoga's TypeScript wrapper and WebAssembly
binary from the Jest build in the same Node process. Pass the
original website helper too. The comparison compiles it in memory
with the copy of TypeScript installed in the reference workspace.

```sh
(
  set -eu
  cd ../tower
  src=scaffolding/tests/flexbox
  "$tc" scaffolding/host/guest_posix.tower --library --emit object -o "$out/posix.o"
  for name in checked_errors logger_output node_errors node_layout java_errors generator_host java_values java_getters measure_transport kotlin_authored; do
    "$tc" "$src/$name.tower" --library --emit object -o "$out/$name.o"
  done
  for name in checked_errors logger_output; do
    clang-19 -fuse-ld=lld "$out/$name.o" "$out/host.o" "$out/posix.o" -o "$out/$name"
    "$out/$name" > "$out/$name.log" 2> "$out/$name.err"
    cat "$out/$name.log"
  done
  clang-19 -shared -fuse-ld=lld "$out/node_errors.o" "$out/host.o" "$out/posix.o" -o "$out/node_errors.node"
  node "$out/node_errors.node"
  clang-19 -shared -fuse-ld=lld "$out/node_layout.o" "$out/host.o" "$out/posix.o" -o "$out/node_layout.node"
  node --expose-gc --experimental-transform-types --disable-warning=ExperimentalWarning \
    "$out/node_layout.node" "$out/reference-js/javascript/src/load.ts" \
    "$out/reference-js/website/src/components/FlexStyle.ts"
  clang-19 -shared -fuse-ld=lld "$out/generator_host.o" "$out/host.o" -o "$out/generator_host.node"
  (cd ../yoga && node "$out/generator_host.node")
  vm=/usr/lib/jvm/java-17-openjdk-amd64/lib/server
  clang-19 -fuse-ld=lld "$out/java_errors.o" "$out/host.o" "$out/posix.o" \
    -L"$vm" -Wl,-rpath,"$vm" -ljvm -o "$out/java_errors"
  "$out/java_errors" --stress > "$out/java_errors.log" 2> "$out/java_errors.err"
  test "$(wc -l < "$out/java_errors.log")" = 11
  printf '%s\n' 'Expect custom baseline function to not return NaN' | cmp - "$out/java_errors.err"
  clang-19 -fuse-ld=lld "$out/java_values.o" "$out/host.o" \
    -L"$vm" -Wl,-rpath,"$vm" -ljvm -o "$out/java_values"
  "$out/java_values" "-Djava.class.path=$out/reference-jvm/classes:$out/reference-jvm/maven/kotlin-stdlib-2.1.20.jar"
  jvm="$out/reference-jvm"
  cp=$(printf '%s:' "$jvm"/maven/{kotlin-stdlib*,loader-classes,annotation*,nativeloader*}.jar)
  clang-19 -fuse-ld=lld "$out/java_getters.o" "$out/host.o" "$out/posix.o" \
    -L"$vm" -Wl,-rpath,"$vm" -ljvm -o "$out/java_getters"
  "$out/java_getters" "-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$jvm/native" 2> "$out/getters.err"
  test ! -s "$out/getters.err"
  clang-19 -fuse-ld=lld -Wl,--wrap=main "$out/kotlin_authored.o" "$out/host.o" "$out/posix.o" \
    -L"$vm" -Wl,-rpath,"$vm" -ljvm -o "$out/kotlin_authored"
  opts=("-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$jvm/native")
  "$out/kotlin_authored" "${opts[@]}" > "$out/authored.log" 2> "$out/authored.err"
  test ! -s "$out/authored.err"
  grep -E '^[A-Za-z_][A-Za-z_0-9]*$' "$out/authored.log" | sort > "$out/authored.names"
  test "$(sort -u "$out/authored.names" | wc -l)" = 113
  for pair in order:testOrderAssignment copy:testCopyStyle index:testPositionTypeAffectsLayout \
    baseline:test_align_baseline_parent_using_child_in_row_as_reference; do
    rc=0
    key="$out/authored-${pair%:*}"
    "$out/kotlin_authored" "${opts[@]}" "--wrong-${pair%:*}" > "$key.log" 2> "$key.err" || rc=$?
    test "$rc" = 1 && test ! -s "$key.err"
    grep -Fxv "${pair#*:}" "$out/authored.names" > "$key.expected"
    grep -xFf "$out/authored.names" "$key.log" | sort | cmp - "$key.expected"
  done
  for group in exceptions measure-only nan later turn lane nested-lanes policy lane-panels inner-grid minimum-retry nested-minimum logger; do
    "$out/java_getters" "-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$jvm/native" \
      "--$group" > "$out/getters-$group.log" 2> "$out/getters-$group.err" || exit 1
    if [ "$group" = nan ] || [ "$group" = logger ]; then
      lines=34
      if [ "$group" = logger ]; then lines=2; fi
      test "$(wc -l < "$out/getters-$group.err")" = "$lines" || exit 1
      test "$(sort -u "$out/getters-$group.err")" = 'Expect custom baseline function to not return NaN' || exit 1
    else
      test ! -s "$out/getters-$group.err" || exit 1
    fi
  done
  view="$out/observed-jvm"
  mkdir -p "$view"
  # Keep the pinned C++ getters visible alongside Yoga's own exception handler.
  checks="$out/shared-retry"
  mkdir -p "$checks"
  clang++-19 -shared -fuse-ld=lld -Wl,-soname,libyoga.so \
    "$jvm/native/CMakeFiles/yoga.dir/jni/"*.cpp.o "$jvm/native/yoga/libyogacore.a" \
    -o "$checks/libyoga.so"
  "$tc" "$src/shared_retry.tower" --library --emit object --jobs 1 -o "$checks/retry.o"
  clang++-19 -fuse-ld=lld "$checks/retry.o" "$out/host.o" "$out/posix.o" \
    -L"$checks" -L"$vm" -Wl,-rpath,"$vm:$checks" -lyoga -ljvm -o "$checks/retry"
  for mode in 0 1; do
    for way in ltr rtl; do
      opts=("-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$checks")
      if [ "$way" = rtl ]; then opts+=(--rtl); fi
      key="$checks/$mode-$way"
      FLEXBOX_FUSED_SIZES=$mode "$checks/retry" "${opts[@]}" > "$key.log"
      tail -1 "$key.log"
      FLEXBOX_FUSED_SIZES=$mode "$checks/retry" "${opts[@]}" --with-backup > "$key-backup.log"
      cmp "$key.log" "$key-backup.log"
      rc=0
      FLEXBOX_FUSED_SIZES=$mode "$checks/retry" "${opts[@]}" --wrong-retry > "$key-control.log" || rc=$?
      test "$rc" = 1
      test "$(grep -c '^DIFF' "$key-control.log")" = 1
      grep '^DIFF flow seed=2 .* top ' "$key-control.log"
      grep -Fx "CATCH copies cases=1024 rejected=928 observed=28416 maxima repairs=928 failed=1" "$key-control.log"
    done
    opts=("-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$checks" --grid-baseline)
    key="$checks/$mode-grid"
    FLEXBOX_FUSED_SIZES=$mode "$checks/retry" "${opts[@]}" > "$key.log" 2> "$key.err"
    grep -Fx "CATCH grid cases=84 rejected=84 observed=1768 baselines calls=248 failed=0" "$key.log"
    grep -Fx "MEASURE grid calls=54" "$key.log"
    test "$(grep -c '^Expect custom baseline function to not return NaN$' "$key.err")" = 84
    rc=0
    FLEXBOX_FUSED_SIZES=$mode "$checks/retry" "${opts[@]}" --wrong-retry > "$key-control.log" 2> "$key-control.err" || rc=$?
    test "$rc" = 1
    test "$(grep -c '^DIFF' "$key-control.log")" = 2
    grep '^DIFF line seed=13 pass=1 node=4 baseline-height ' "$key-control.log"
    grep '^DIFF line seed=61 pass=1 node=8 baseline-receiver ' "$key-control.log"
    opts=("-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$checks" --grid-measure)
    key="$checks/$mode-panels"
    FLEXBOX_FUSED_SIZES=$mode "$checks/retry" "${opts[@]}" > "$key.log" 2> "$key.err"
    grep -Fx "CATCH panels cases=64 rejected=64 observed=1344 measure calls=428 failed=0" "$key.log"
    test "$(grep -c '^Scale factor should not be less than zero$' "$key.err")" = 64
    rc=0
    FLEXBOX_FUSED_SIZES=$mode "$checks/retry" "${opts[@]}" --wrong-retry > "$key-control.log" 2> "$key-control.err" || rc=$?
    test "$rc" = 1
    test "$(grep -c '^DIFF' "$key-control.log")" = 1
    grep '^DIFF nested seed=3 pass=1 node=3 offer-x ' "$key-control.log"
    cmp "$key.err" "$key-control.err"
    opts=("-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$checks" --shared-measure)
    key="$checks/$mode-copies"
    FLEXBOX_FUSED_SIZES=$mode "$checks/retry" "${opts[@]}" > "$key.log" 2> "$key.err"
    grep -Fx "CATCH copies cases=64 rejected=64 observed=2436 measure calls=428 failed=0" "$key.log"
    test "$(grep -c '^Scale factor should not be less than zero$' "$key.err")" = 64
    rc=0
    FLEXBOX_FUSED_SIZES=$mode "$checks/retry" "${opts[@]}" --wrong-retry > "$key-control.log" 2> "$key-control.err" || rc=$?
    test "$rc" = 1
    test "$(grep -c '^DIFF' "$key-control.log")" = 1
    grep '^DIFF shared seed=3 pass=1 node=3 offer-x ' "$key-control.log"
    cmp "$key.err" "$key-control.err"
  done
  event=_ZN8facebook4yoga5Event7publishEPK6YGNodeNS1_4TypeERKNS1_4DataE
  "$tc" "$src/java_event_hook.tower" --library --emit object -o "$view/observer.o"
  clang++-19 -shared -fuse-ld=lld -Wl,--gc-sections,--wrap="$event",-soname,libyoga.so \
    -Wl,--version-script=../yoga/java/yogajni.version "$view/observer.o" \
    "$jvm/native/CMakeFiles/yoga.dir/jni/"*.cpp.o "$jvm/native/yoga/libyogacore.a" \
    -o "$view/libyoga.so"
  clang-19 -fuse-ld=lld -Wl,--export-dynamic-symbol=flexbox_java_event \
    "$out/java_getters.o" "$out/host.o" "$out/posix.o" \
    -L"$vm" -Wl,-rpath,"$vm" -ljvm -o "$view/check"
  opts=("-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$view")
  for group in exceptions measure-only nan later turn lane nested-lanes policy lane-panels inner-grid minimum-retry nested-minimum logger; do
    "$view/check" "${opts[@]}" "--$group" --events > "$view/$group.log" 2> "$view/$group.err"
    cmp "$out/getters-$group.err" "$view/$group.err"
    grep -Fx 'EVENTS differing_passes=0 differences=0' "$view/$group.log"
    count=$(sed -n 's/^EVENTS attempts=[0-9]* interrupted=\([0-9]*\) .*/\1/p' "$view/$group.log")
    test "$count" -gt 0
    status=0
    "$view/check" "${opts[@]}" "--$group" --wrong-end > "$view/$group-bad.log" 2> "$view/$group-bad.err" || status=$?
    test "$status" = 1
    grep -Fx "EVENTS differing_passes=$count differences=$count" "$view/$group-bad.log"
  done
  clang-19 -fuse-ld=lld -Wl,--wrap=main "$out/measure_transport.o" "$out/host.o" "$out/posix.o" \
    -L"$vm" -Wl,-rpath,"$vm" -ljvm -o "$out/measure_transport"
  "$out/measure_transport" "-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$jvm/native" \
    > "$out/measure.log"
  status=0
  "$out/measure_transport" "-Djava.class.path=$jvm/classes:$cp" "-Djava.library.path=$jvm/native" \
    --unsigned > "$out/measure-control.log" || status=$?
  test "$status" = 1
  grep -q 'geometry_misses=60 trace_misses=36' "$out/measure-control.log"
)
```

The `java_values` program checks three constants, 115,712 pairs and
231,424 pair hash codes against `YogaValue` through OpenJDK. It keeps
the original 65,536 pairs and compares every combination of seven units
and 32 float payloads on both sides. The optional
[`flexbox.jvm_values`](../scaffolding/library/flexbox/jvm_values.tower)
adapter maps all seven public Java units. Fit-content has code 5 and
stretch has code 6. Style getters return NaN for keywords. Values
constructed directly in Java can carry any payload. Equality ignores
that payload for auto and undefined. All other units distinguish signed
zeros and treat all NaNs as equal. The JVM hash uses the payload even
for manually constructed keyword values.

The [shared child comparison](../scaffolding/tests/flexbox/shared_retry.tower)
uses the pinned C++ library for layout and all node reads. Yoga's
[exception handler](https://github.com/react/yoga/blob/d2023f775376c1e8bf7895983a0f2d34052d22c1/java/jni/YGJNIVanilla.cpp#L337-L376)
allows the caller to inspect the tree after a logic error. An empty
mapping leaves publication flags untouched. Both Tower arithmetic
modes use the same native reference. The portable library and its unit
tests run independently of this comparison. With `--with-backup` the
Tower side handles the same missing offers through
`flex_java_layout_keep_completed`. Check the actual exception class and
message, one diagnostic and the same recovery state as the direct call.

With `--grid-baseline`, the same driver invokes C++ directly on every
successful layout. Only the 84 deliberately invalid baselines use the
exception handler. Each emits the expected diagnostic on standard error.
The driver compares the callback arguments, then reads every node after
the failure, the retry and the repeat. Some retries return to the previous
width. Histories 20 through 35 change scale before failure or retry.
Histories 36 through 51 measure an auto-width grid before placement.
Compare its padding and overflow as soon as the baseline fails. A
retry at the old width must revisit the children if the scale changed.
Histories 52 through 83 use shallow copies with direct or nested labels,
with and without measurement. Check the actual callback receiver,
including when the source and copy share a context. These 84 histories
cover 316 attempts, 1,768 node observations, 248 baselines and 54
measurements. The control changes the height in history 13 and
substitutes the source ID for the clone in history 61.

With `--grid-measure`, either label in a two-column grid can fail.
A negative scale passed inside the native callback raises a logic error
before Yoga stores it. Check the exact exception and the edges visible
inside the callbacks. The root direction also supplies the owner
direction on both paths. The 64 histories cover a cold or warm start,
one or two levels of panels, two retry widths, both directions and
constant or changing scales. Each mode checks 224 layout attempts,
1,344 node observations and 428 calls. The control replaces the first
width offer in history 3 with 99 and must report exactly one difference.
With `--shared-measure` repeat the same inputs on a shallow copy.
Pair the owners and descendants after each call, check which node
received each query and read both source and destination. This gives
2,436 node observations over 224 attempts. Half of the histories supply
exactly one backup per occupied slot before the layout adds clones.

The [layout getter comparison](../scaffolding/tests/flexbox/java_getters.tower)
uses the original native library through OpenJDK with `-Xcheck:jni`.
It checks 63 authored size reads for width, height, their four min/max
bounds and flex basis. The checks compare the unit object and raw float
bits at defaults, after 35 setters, on a copy, and after resetting the
source and reading both nodes.
It checks geometry, direction and seen state. For each computed edge,
it compares float bits or the IllegalArgumentException and message.

| Histories | Snapshots | Edge queries | Expected rejections |
| --- | ---: | ---: | ---: |
| 32 combinations of setters, style copies, detachment, reuse and reset | 608 | 16,416 | 1,728 |
| 32 clone histories before and after publication | 816 | 22,032 | 2,688 |
| 22 histories with direction queries during callbacks | 424 | 11,448 | 0 |

The last group includes 72 ordinary measurements, 24 dedicated
minimum queries and 36 baseline reads across 132 successful layouts.
Six more calls check exception identity and retry. The checks also
cover a minimum query serviced by an ordinary measure function. Over
all 138 attempts, check 76 ordinary measurements, 26 minimum queries
and 36 baselines, with six throws. The recorder identity distinguishes
dedicated minimum callbacks from fallback calls with the same offer.

Nine more histories check 12 named Kotlin cases through the public
JVM methods. They cover style and layout direction, flex direction,
all ten justification codes in each of three fields, reset and
measured-node rounding. The 16 layout snapshots add 432 edge queries
including nine expected rejections. The fixed-size root retains an
object and both callback registrations before reset. Reset clears
all three. Neither callback runs on this root. In a 100-point row
of three equal shares the measured child gets 34 pixels, then 33
with default rounding and 34 again after reassigning the same
measure function on a fresh tree.

The same driver pairs the remaining 90 unit companions with live
methods on the original Kotlin classes. These cover 79 style cases,
nine node cases and two baseline cases. Across 25 histories, compare
21 scalar results, 141 lengths with units and 18 border values.
Another 45 layout scenarios check 91 snapshots, 2,457 edge queries and
21 expected rejections. They include the outer positions of nested
baseline rows and columns. Shared setups can cover more than one named
case. The comparisons use OpenJDK 17 with JNI checking on Linux x64.
Android lifecycle and platform-specific logging still need separate runs.

For the optional [Tower adapter](../scaffolding/library/flexbox/jvm_getters.tower),
keep a stationary, default-initialized `FlexJavaLayout` for each
node at index `id - 1`.
Use `flex_java_set_edge` and `flex_java_reset` to retain setter history
even across a reset. A style copy alone leaves the history unchanged.
Call `flex_java_publish` after a successful layout. It consumes native
new-layout flags, so read those first if another consumer needs them.
Read the published fields and use `flex_java_layout_edge`,
`flex_java_has_new_layout` and `flex_java_mark_seen` between layouts.
An invalid shorthand on a published family yields a recoverable
argument error. Raw style edits bypass setter tracking.

For callbacks that can throw, the binding can retain successful native
work while leaving the last published Java layout intact. Use
`flex_java_layout_keep_completed` with an exclusive tree and one
`FlexBackup` per occupied slot. The same restrictions as for
`flex_try_layout` apply. Keep the child lists private and leave
`tree.events` unset. To observe retries, use `flex_java_layout_with_events`
with a separate `FlexEvents` pointer as its final argument. The listener
runs synchronously even if the attempt later fails. Keep it independent
of the JVM and of the state being restored.
On failure, handle the pending exception before making more JNI calls.
Read the dirty bit from the native node and the geometry from its
previously published view. Publish only after a successful retry.
The original `flex_java_layout` remains available for complete rollback.

The retry modes exercise the original Kotlin classes through JNI. Each
snapshot reads nine edge selectors for each of margin, padding and
border, including expected rejections.

| Mode | Histories | Snapshots | Edge queries |
| --- | ---: | ---: | ---: |
| `--exceptions` | 21 | 314 | 8,478 |
| `--nan` | 17 | 264 | 7,128 |
| `--later` | 37 | 876 | 23,652 |
| `--turn` | 48 | 864 | 23,328 |
| `--lane` | 96 | 2,176 | 58,752 |
| `--nested-lanes` | 112 | 3,200 | 86,400 |
| `--policy` | 46 | 732 | 19,764 |
| `--lane-panels` | 224 | 6,400 | 172,800 |
| **Total** | **601** | **14,826** | **400,302** |

`--measure-only` repeats a subset and adds no histories to the total.
The eight retry groups compare 4,148 callback entries and exits across
2,263 layout attempts. Of those attempts, 692 make no callbacks. Check
the receiver, order, callback kind, width and height bits and both
measurement modes. A JVM method handle records each exit with
`tryFinally`, preserving the original result or exception. The 2,468
measurements and 1,680 baselines include 584 throws and 17 returns of
NaN that are rejected after the callback.

### Kotlin layout getters on fresh nodes

The [authored case driver](../scaffolding/tests/flexbox/kotlin_authored.tower)
checks all 113 methods from the style, node and reference baseline
classes on Linux x64. Each name appears on its own output line after
the corresponding check passes. The seven other Kotlin registrations
cover exceptions, loggers and equality. Keep the broad getter histories
for comparisons of other inputs and callback order.

| Module | Names | Coverage |
|---|---:|---|
| [Scalars](../scaffolding/tests/flexbox/kotlin_scalars.tower) | 28 | Defaults, assignment, negative order, aspect ratio and web defaults |
| [Lengths](../scaffolding/tests/flexbox/kotlin_lengths.tower) | 25 | 195 pairs of dimension, edge, style copy and default reads |
| [Nodes](../scaffolding/tests/flexbox/kotlin_nodes.tower) | 22 | Construction, geometry, rounding, publication, reset, baseline and measure calls |
| [Public values](../scaffolding/tests/flexbox/kotlin_values.tower) | 29 | 26 indexed child lookups and three two-float measurement results |
| [Existing modes](../scaffolding/tests/flexbox/java_getters.tower) | 9 | Two child lookups, direction, computed edges and seen-state transitions |

The nested JVM baselines now compute half of the actual height using
a method handle for `Math.scalb`. Compare all 16 authored coordinates.
The wrong-index check selects a different child with the same Y value,
so identity has to be checked independently. The three other controls
change the order write, the expected copied height and the final
baseline position. Each control removes exactly one passing name.

Six `java_getters` modes compare nine existing Kotlin cases with Tower
through OpenJDK 17 and `-Xcheck:jni`. The first two cases belong to
`YogaNodeStylePropertiesTest` and the other seven to `YogaNodeTest`.
The two classes passed 87 and 24 tests respectively in JUnit Vintage. These 111 tests are part of the 120 Kotlin registrations.

| Mode | Original methods | Paired check | Control |
| --- | --- | --- | --- |
| `--basis-lookup` | `testFlexBasisPercentAffectsLayout` | Height 200, child bases 60% and 40%. Read child 1, height 80. | Tower reads child 0, height 120. |
| `--child-lookup` | `testDisplayAffectsLayout` | Offer 200 × 200. Both children have grow factor 1 and the first has display NONE. Read child 1, height 200. | Tower reads child 0, height 0. |
| `--layout-rtl` | `directionIsPassedThrough` | An unsized RTL root publishes RTL. | Expect LTR. |
| `--layout-margin` | `testLayoutMargin` | Read four physical margins. | Expect bottom 5. |
| `--layout-edges` | `testLayoutPadding`, `testLayoutBorder` | Read four physical edges on each of two fresh roots. | Expect bottom 5 on both. |
| `--layout-state` | `calculatingLayoutMarksLayoutAsUnseen`, `calculatedLayoutCanBeMarkedSeen`, `recalculatingLayoutDoesMarkAsUnseen` | Check `hasNewLayout` after each step on three unstyled roots. The ten snapshots include final results true, false and true. | Invert only the three final expectations. |

Both lookups check identity and read the height on the child returned
by `getChildAt` and `flex_child_at`. The edge cases set start, end, top
and bottom to 1, 2, 3 and 4 on separate 100 × 100 roots with inherited
direction. Read left, right, top and bottom and compare the float bits.
All modes except `--child-lookup` pass two undefined layout constraints.

Run this Bash block after the Tower host checks with the same `out`.
Each control must exit 1 and report the indicated number of differences.

```bash
(
  set -euo pipefail
  jvm="$out/reference-jvm"
  cp=$(printf '%s:' "$jvm"/maven/{kotlin-stdlib*,loader-classes,annotation*,nativeloader*}.jar)
  opts=("-Djava.class.path=$jvm/classes:${cp%:}" "-Djava.library.path=$jvm/native")
  for pair in basis-lookup:2 child-lookup:2 layout-rtl:1 layout-margin:1 layout-edges:2 layout-state:3; do
    mode=${pair%:*}
    differences=${pair#*:}
    log="$out/getters-$mode"
    "$out/java_getters" "${opts[@]}" "--$mode" > "$log.log" 2> "$log.err"
    test ! -s "$log.err"
    tail -n 1 "$log.log" | grep ' differences=0$'
    status=0
    "$out/java_getters" "${opts[@]}" "--wrong-$mode" > "$log-bad.log" 2> "$log-bad.err" || status=$?
    printf '%s exited %s\n' "--wrong-$mode" "$status"
    test "$status" = 1
    test ! -s "$log-bad.err"
    tail -n 1 "$log-bad.log" | grep " differences=$differences$"
  done
)
```

### Events during interrupted layouts

The optional [Tower probe](../scaffolding/tests/flexbox/history_events.tower)
identifies each native node before entering the JVM layout call. A
[test-only observer](../scaffolding/tests/flexbox/java_event_hook.tower)
forwards the native publisher call and copies the borrowed payload
before it expires. The commands above use the original JNI objects
from the Linux x64 build in a separate library. The stock library and
its comparison stay unchanged.

With `--events`, the original eight retry groups match 23,735 ordered events
over 2,263 attempts. The two failing logger attempts add 14 events.
Compare the node, event kind, visit type, input modes and dimensions,
measurement result, reason and all pass counters. Compare float bits
and accept two NaNs as equal. The trace has room for five nodes and
128 events per attempt. It fails if either limit is exceeded.

A measurement or baseline that throws leaves the corresponding start
event without an end. A dedicated minimum can throw before either
event. A baseline that returns NaN includes the callback end before
validation rejects it. None of these failures publishes a layout end. The `--wrong-end` control appends one and must fail exactly
once per interruption. The extra `--measure-only` check repeats four
of these interruptions. Use `--verbose` in place of `--events` to see
each pair. A missing native trace also fails the comparison.

In grid retries a fixed 12 by 7 item finishes a measurement before
its sibling throws on a change of direction. Retrying in the new
direction reuses that measurement. Restoring the old direction
measures again. Both paths need a fresh final layout for the first
item. The [three-node regression](../scaffolding/tests/flexbox/events_test.tower)
checks both paths without a JVM.

`--minimum-retry` adds 288 histories with a dedicated minimum callback.
Use a cold or previously laid out column, shrink the available width
and optionally change direction, change scale or switch to a row.
Throw during the minimum or the ordinary measurement that follows.
A completed minimum survives on a clean leaf. On the next pass its
validity depends on the last completed direction and configuration.
Compare 702 minimum calls and 570 ordinary calls, 2,016 public views,
54,432 edge reads and 3,872 events over 1,008 attempts. In 144 of
these attempts only the beginning of the pass is visible.

Those groups together, counting the overlapping measurement subset
once, match 27,621 events in 3,273 attempts. The extra end control
fails all 891 interruptions, each with exactly one difference.

`--nested-minimum` separately checks a five-node card. Lay out a
heading above an icon and label at width 70 in LTR. Switch to RTL
at width 20 and throw from the first label baseline. After the
exception, the last successful publication remains visible. Retry at
20 and then repeat unchanged. The retry starts with the baseline
because the leaf completed its ordinary measurement before the throw.
Compare 25 snapshots, 675 edge reads and 51 events. An extra end
event must fail only the interrupted attempt.

`--lane-panels` puts a stack inside a regular grid or another stack.
It compares the first panel when a later child throws. It checks the
original exception object, successful retry and a final cached repeat.
With the pinned implementation the 224 repeats make no callbacks.

`--inner-grid` interrupts the label in the first panel itself. A 50%
track gives the 37-point label an exact 18.5-point offer. Throw there,
then retry in RTL or return to LTR. The first retry visits the grid
from its measurement cache. The second must measure the label again.
The two histories add eight attempts with 132 events. The two extra
end events from `--wrong-end` must fail both interrupted attempts.

Call `flex_java_clone_view` with the destination and source views for
each cloned node. Before the first publication each clone has its own
seen flag. Readers of the same published result share the flag until
it is consumed or a reader gets a new result. The views form a ring.
Call `flex_java_unlink` before discarding a slot while others survive.
Marking a result seen or unlinking one reader can visit the entire ring.

At the start of every measure callback, including a minimum query,
call `flex_java_measure_direction(view, tree)` on the active tree.
An existing publication still supplies the visible direction. Before
one exists, an ordinary measurement updates the fallback direction.
A minimum query preserves it, even if the minimum query is the first
callback and the fallback is still `Inherit`. A baseline callback
reads `view.direction` directly.

The optional [Node-API adapter](../scaffolding/library/flexbox/node_layout.tower)
borrows JavaScript handles in a single synchronous scope. Allocate a
`FlexJsHost` with the active environment and zero status. Register with
`flex_js_attach` on a private node with an unused context. Give each
node one `FlexJsNode` and each function one `FlexJsSample`, shared
across that function's registrations. `flex_js_set_callbacks` can set
the initial callbacks or replace them on the same binding between
layouts. Pass the existing sample to keep its cached answer when
changing the dirtied listener. A new measure function needs its own
sample. Replacing it leaves the layout clean until a dirty mark or
another invalidation. Keep the host, samples and bindings stationary. Call
`flex_js_detach` before the handle scope closes. The adapter owns the
context slot while attached. On a host error check the first status
and any pending exception. The retry example uses `flex_try_layout` to
roll back the tree. A computed layout is a new seven-property object.

The [live comparison](../scaffolding/tests/flexbox/node_layout.tower)
repeats all 37 handwritten registrations using real JavaScript objects.
It adds no registrations to the inventory.

* 17 cases cover missing dimensions, overflow, dirty notifications
  and layout flags. Additional checks include 32 histories sharing a
  callback result, an unconstrained measurement receiving two calls,
  failure and retry on the Tower side, and 98 collected weak references.
  The ordered histories check prepending children, parent and child
  identity, a second measure registration on the same child and
  removal of the dirtied listener by reset. A separate history checks
  cached answers and callback replacement under unchanged constraints.
  A seven-layout history samples five measurements and ten dirtied
  callbacks. Compare the authored width, computed rectangle, leading
  padding, overflow and dirty and new-layout flags on the live objects.
  After marking the previous layout seen, the parent's new-layout flag
  stays clear during its child's measurement. It is set before the
  parent's layout visit. The history changes auto width to 50 percent,
  37 points and back to auto, then checks padding, repeated dirtiness
  and a clean cache hit.
* [Nine cases](../scaffolding/tests/flexbox/node_style.tower) cover
  computed edges, errata, flex basis and baselines. The conversion
  matrix covers 348 inputs, 127 rejections, 40 gap layouts, three
  thrown object identities and seven collected weak references.
* [Ten cases](../scaffolding/tests/flexbox/node_grid.tower) check
  grid styles. The program reads 96 line values and 46 justification
  values and compares 15 layouts, 12 more with typed track inputs
  and two checking dirty flags after assigning grid line zero. Both
  nested minmax rejections preserve the computed layout. A child
  renders at the previous width of 100 and then at 60 after a valid edit.
  Another 24 getter failures and 72 layouts check error priority,
  partial edits and retry for template and automatic rows and columns.
  Two style copies check that a grid becomes dirty when an unwritten
  track changes to auto or a fractional minimum changes to zero points.
  These declarations can differ even when both layouts look identical.
* [One playground case](../scaffolding/tests/flexbox/node_playground.tower)
  checks two layouts against the website helper. Omitting its path
  reports a skip.

The optional [style adapter](../scaffolding/library/flexbox/node_style.tower)
keeps a `FlexJsStyle` alongside each fresh node. Use its setters and
`flex_js_reset_style` consistently. The record keeps track of fields
that used floating storage. Gap declarations live in the node style,
so style copies and host reads see the same shorthand and overrides.
A compact zero loses its sign,
whereas a field that needed floating storage can retain negative zero
after a keyword assignment.

For a style copy, use `flex_js_copy_style(target, source, storage)`.
An equal copy leaves the target's storage history intact. A changed
copy takes the source's history, including the fields that preserve
the sign of zero. If the target uses a `FlexJsGrid`, use
`flex_js_copy_grid_style(target, source, grid, storage)` with its own
grid record instead. A later line edit then keeps the copied column
and justification. Copying a plain style clears the grid record.
Supply `FlexStyleStorage` with private track and area buffers for
a grid source. For a plain source, storage can be null. Keep the
record and buffers alive while in use. A rejected copy leaves the
target and its layout cache unchanged.

The [grid adapter](../scaffolding/library/flexbox/node_grid.tower)
keeps flex-start and flex-end distinct from the logical start and end.
An omitted justify-items value reads as stretch. Explicit auto survives
a round trip. Keep one initially empty `FlexJsGrid` per fresh or reset
style. Call `flex_js_set_tracks` with a dense array and a scratch buffer
disjoint from every live track list. Avoid reentering layout or changing
the array during conversion. Track getters can run more than once.
After the nesting check the wrapper reads each range side separately
for its type and value. If a getter supplies a minmax tag only during
numeric conversion, that tag reaches the native setter as auto.

**The grid can borrow scratch even when the setter returns false.**
Insufficient storage and nested minmax rejection leave the list alone.
The initial scan also rejects a hole, null or undefined track with a
TypeError before it resizes the list. Optional minmax sides may still
be absent. If a getter removes a slot during the initial scan after
that slot was read, the subsequent write pass skips it. If a slot
instead holds null or undefined on that pass, the type read throws.
After the nesting check the setter resizes the list and dirties the
node. A subsequent throwing value getter leaves earlier writes in place.
Unwritten entries retain the old values within the previous list. Newly
added entries stay undefined until written. Inspect the selected list
after either return value.

```tower
var axis = columns ? &grid.data.columns : &grid.data.rows;
var list = automatic ? axis.automatic : axis.tracks;
var borrowed = list.count != 0 && list.data == scratch;
```

If `borrowed` is true, keep the buffer stationary and alive until
the last reference to it is gone. Use another disjoint buffer for a
retry. Keep the grid itself stationary while the node references it.
To decode without editing a node, use `flex_js_tracks` with separate
storage and consume its output only on success.
These checks exercise Node 22 with synchronous handles. Browser hosting and
cross-thread callback use remain open.

The JVM error program uses JNI 1.6 with `-Xcheck:jni`. It checks environment
lookup, preservation of a pending exception on a skipped check, and
capture and rethrow of the original object. On callback failure,
`flex_java_layout` restores the tree, suppresses further callbacks and
returns with the exception pending. Stress mode repeats each of the
four callback histories 1,024 times. A nonnumeric baseline produces an
IllegalStateException and a fatal diagnostic. The logger test keeps a
weak Java reference and checks reachability before and after removal.

In a separate run, `java_getters --logger` compares both
`YogaLoggerTest` registrations using two independent proxies for the
original Kotlin `YogaLogger` interface. It checks which logger is
attached, fatal severity and text, removal before a second exception
and collection of both targets through Java weak references. It also
compares nine layout snapshots and 243 edge queries. Use OpenJDK 17
with explicit GC enabled. The test observes reachability through the
public configuration API. It cannot separate Kotlin retention from
the lifetime of native references.

On this JVM, `-Xcheck:jni` reports a missing exception check following
`CallStaticObjectMethodV` in the original logger path. The original
Kotlin test produces the same warning without a Tower logger. Expect
two default baseline diagnostics on stderr after removing the loggers,
one from each engine.

Use each environment on its attached thread. Keep the registration
stationary and use a private, otherwise empty configuration context.
Detach before changing, copying or releasing the config. Release any
independently captured throwable with `flex_java_release`. These adapters
cover specific host interactions. A full Java or JavaScript framework
binding is outside this test.

### Generator and JNI contracts

Use the existing Linux x64 setup, Tower compiler, `host.o`, Node 22.23.5 and pinned Yoga `d2023f775376c1e8bf7895983a0f2d34052d22c1`. From Tower's root, set `tc` and `out` to absolute paths. The generator reads the checkout's original TypeScript tests, CSS parser and C++ emitter. The CMake JVM build above creates the three JNI objects under `$out/reference-jvm/native/CMakeFiles/yoga.dir/jni`. To obtain just those objects for a standalone run, use the same JDK 17 headers and CMake configuration.

```bash
(
  set -euo pipefail
  yoga=$(cd ../yoga && pwd -P)
  test "$(git -C "$yoga" rev-parse HEAD)" = d2023f775376c1e8bf7895983a0f2d34052d22c1
  native="$out/reference-jvm/native"
  jni="$native/CMakeFiles/yoga.dir/jni"
  objects=("$jni"/{corefunctions,YogaJniException,common}.cpp.o)
  if [ ! -f "${objects[0]}" ] || [ ! -f "${objects[1]}" ] || [ ! -f "${objects[2]}" ]; then
    jdk=/usr/lib/jvm/java-17-openjdk-amd64/include
    cmake -S "$yoga/java" -B "$native" -G Ninja -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_C_COMPILER=/usr/bin/gcc -DCMAKE_CXX_COMPILER=/usr/bin/g++ -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
      -DCMAKE_CXX_FLAGS="-include cstdint -I$jdk -I$jdk/linux -DJNINativeInterface=JNINativeInterface_ -DJNIInvokeInterface=JNIInvokeInterface_ -Wno-error=write-strings"
    ninja -C "$native" CMakeFiles/yoga.dir/jni/{corefunctions,YogaJniException,common}.cpp.o
  fi
  for name in generator_host jni_contracts; do
    "$tc" "scaffolding/tests/flexbox/$name.tower" --library --emit object --jobs 1 -o "$out/$name.o"
  done
  clang-19 -shared -fuse-ld=lld "$out/generator_host.o" "$out/host.o" -o "$out/generator_host.node"
  clang++-19 -fuse-ld=lld "$out/jni_contracts.o" "$out/host.o" "${objects[@]}" \
    -Wl,--defsym=oracle_jni_type=_ZTIN8facebook4yoga10vanillajni16YogaJniExceptionE \
    -Wl,--export-dynamic-symbol=oracle_jni_type -ldl -o "$out/jni_contracts"
  cd "$yoga"
  node "$out/generator_host.node" --report > "$out/generator-host.log"
  grep -Fx 'generator JS cases=3 strings=16 caught_errors=25 mismatches=0' "$out/generator-host.log"
  grep -Fx 'live inputs=41 error_messages_differ=0' "$out/generator-host.log"
  grep -Fx 'supplemental inputs=17 mismatches=0' "$out/generator-host.log"
  "$out/jni_contracts" > "$out/jni-contracts.log"
  test "$(grep -c '^PASS' "$out/jni-contracts.log")" = 5
  for mode in wrong wrong-error wrong-message; do
    rc=0
    node "$out/generator_host.node" "--$mode" > "$out/generator-$mode.log" || rc=$?
    test "$rc" = 1
    test "$(grep -c '^FAIL' "$out/generator-$mode.log")" = 1
  done
  rc=0
  "$out/jni_contracts" --wrong > "$out/jni-wrong.log" || rc=$?
  test "$rc" = 1
  grep '^FAIL.*assertNoPendingJniExceptionIfSkipsCheckWhenConditionFalse' "$out/jni-wrong.log"
  rc=0
  "$out/jni_contracts" --wrong-repeat > "$out/jni-wrong-repeat.log" || rc=$?
  test "$rc" = 1
  test "$(grep -c '^FAIL' "$out/jni-wrong-repeat.log")" = 1
  grep '^FAIL.*ensureInitializedReturnsVersionAndPopulatesEnv' "$out/jni-wrong-repeat.log"
)
```

All 16 successful strings and 25 rejection messages match exactly. Both implementations must also satisfy the original regular expressions. The `--wrong-message` control changes only the live error input from `0` to `+0`. The same regular expression still matches, and the full message comparison fails once. Seventeen extra probes check a non-ASCII area name, priority, overridden lines, slashes, repeat counts, track bounds and mixed declarations. Replacing a value keeps the key’s original position. Validate only the final value and preserve the order of placement and track setters. For `fit-content(1em)` compare the exact error for the inner value. These add no upstream registrations.

The JNI driver uses controlled function tables and a separate process for each native result. The Linux C++ ABI alias identifies `YogaJniException` by its runtime type. The five checks cover initialization, pending and clean exceptions, a skipped check and a forced error without a pending exception. These outcomes supplement the existing registration counts. The standalone checks have no layout arithmetic mode.

### Packed measurements

Use `flex_java_measure_output(width, height)` in
[`flexbox.jvm_values`](../scaffolding/library/flexbox/jvm_values.tower)
to reproduce Kotlin's `YogaMeasureOutput.make`. The signed bits of the
height are widened before the two words are combined. With a width
of 12.5 and height of negative zero the high word becomes all ones.
It decodes as NaN. Yoga warns and lays out the measured root at width
zero. A callback can also supply its own 64-bit result. Pass that word
directly to `flex_java_measure_size`. For example, the raw result
`0x4148000080000000` preserves the width of 12.5. Ordinary Tower
callbacks returning a `FlexSize` need neither conversion.

The [comparison](../scaffolding/tests/flexbox/measure_transport.tower)
uses the real constructor and both getters on OpenJDK 17. It includes
signed zero, positive and negative NaN payloads, invalid finite sizes
and ordinary positive inputs. Repeat each layout, change direction,
edit the measurement, mark dirty and repeat again. The 112 histories
cover 672 layouts, 1,008 published node states, 27,216 edge reads,
336 ordinary measurements, 168 minimum measurements and 104 layout
warnings. The logger also triggers the reference JNI diagnostic
described above. The `--unsigned` control changes geometry in 12
histories and must exit with status 1.

## By-name inventory

Run this after the original suites, the Tower binding comparisons and
[the workload comparison](flexbox.md#reproduction-on-linux-x64). Keep
the path spellings relative to the Yoga checkout as shown. The reader
expects the report formats above and the summary of each complete run.

Build the two original native workload drivers outside the checkout.
The Clang option keeps a libstdc++ deprecation visible as a warning.

```sh
cmake -G Ninja -S benchmark -B "$out/native-workloads" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER=clang-19 -DCMAKE_CXX_COMPILER=clang++-19 -DCMAKE_CXX_FLAGS=-Wno-error=deprecated-declarations
cmake --build "$out/native-workloads" --target benchmarklegacy benchmarkgrid --parallel 4
for unit in benchmarklegacy benchmarkgrid; do
  "$out/native-workloads/$unit" > "$out/$unit.log" || exit 1
done
"$out/inventory" "$out/fixtures.log" "$base/yoga.xml" "$out/asserts.xml" "$out/jni.xml" \
  --bindings "$out/junit/TEST-junit-vintage.xml" "$out/jest.json" "$out/java.log" "$out/js.log" \
  --java-errors "$out/java_errors.log" \
  --workloads "$out/benchmarklegacy.log" "$out/benchmarkgrid.log" "$out/workloads.log" \
  --numeric "$out/numeric.log" \
  --gentest "$out/gentest.tap" \
  $(git ls-files 'java/tests/*.java' 'java/tests/*.kt' 'javascript/tests/*.test.*' 'benchmark/*.c' 'fuzz/*.cpp') > "$out/inventory.tsv"
cut -f1,2,6 "$out/inventory.tsv" | sort | uniq -c
```

The output has 4,069 data rows. A reference `run` means the original
test passed. A Tower `PASS` in either binding group requires a matching
enabled source registration, original runner result and successful Tower
comparison on the same file and case. Independent Tower checks cover
120 Kotlin and 37 handwritten JavaScript cases plus the three fixture
generator registrations. The optional `--java-errors` must immediately
follow the four binding reports. It joins five native JNI and six Kotlin
registrations to the hosted test by suite and name. Omitting it leaves
those eleven cases open. The other companion labels record mappings to
the tests described in [the ledger](flexbox.md#coverage-ledger). Run
the library and host checks separately to verify those mappings.

The optional `--workloads` flag requires the binding reports. It checks
the two native driver logs, the four JavaScript benchmark registrations
in Jest and the Tower comparison log. Each `layout` row counts an input
whose layout was compared. These rows carry no timing or throughput
claim. The separate `--numeric` flag accepts the complete default
numerical comparison log with zero failures, zero mapping errors and
the required observation count. Supply both options before the
source paths. Omit both to leave the workloads uncredited.
