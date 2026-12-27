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

## By-name inventory

Run this after the original suites and both Tower binding comparisons. Keep
the path spellings relative to the Yoga checkout as shown. The reader
expects the report formats above and the summary of each complete run.

```sh
"$out/inventory" "$out/fixtures.log" "$base/yoga.xml" "$out/asserts.xml" "$out/jni.xml" \
  --bindings "$out/junit/TEST-junit-vintage.xml" "$out/jest.json" "$out/java.log" "$out/js.log" \
  --gentest "$out/gentest.tap" \
  $(git ls-files 'java/tests/*.java' 'java/tests/*.kt' 'javascript/tests/*.test.*' 'benchmark/*.c' 'fuzz/*.cpp') > "$out/inventory.tsv"
cut -f1,2,6 "$out/inventory.tsv" | sort | uniq -c
```

The output has 4,069 data rows. A reference `run` means the original
test passed. A Tower `PASS` in either binding group requires a matching
enabled source registration, original runner result and successful Tower
comparison on the same file and case. Independent Tower checks cover
114 Kotlin and 36 handwritten JavaScript cases plus the three fixture
generator registrations. The six Kotlin exception and logger cases and
the JavaScript exception for nested minmax remain open. A rejection
with an unchanged grid is checked separately.
