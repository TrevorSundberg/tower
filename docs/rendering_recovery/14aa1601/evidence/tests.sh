set -euxo pipefail
q=$PWD
e=$q/evidence
b=$q/build
s=$q/source
export PATH="$q/deps/usr/bin:$(llvm-config-19 --bindir):$PATH"
mkdir -p "$e"/{ctest-enabled,registered,oracles} "$q/saved-tests"
old=("$q"/ref/411*/evidence)
cp "${old[0]}/file-expected.txt" "$e/oracles/file.expected"
sed -n -E '/^[0-9]+: (.* revision=[0-9]+ status=[0-9]+ entries=\[.*\]|passed notification repair, descriptor retirement and concurrent writer checks)$/s/^[0-9]+: //p' "${old[0]}/ctest.log" > "$e/oracles/watch.expected"
test "$(wc -l <"$e/oracles/watch.expected")" = 17
test "$(id -u)" -ne 0
cp "$e/production-deps/tower_backend_native.tower" "$e/production.backend.tower"
cmake -S "$s" -B "$b" -DTOWER_DRIVER_TESTS=ON -DTOWER_EXECUTION_TESTS=ON
/usr/bin/time -v -o "$e/ctest-build.time" cmake --build "$b" -j4 --target towerc tower-temporal-execution-tests tower-temporal-insert-tests
cp "$b"/{towerc,tower_backend_native.tower,CMakeCache.txt,CTestTestfile.cmake} "$e/ctest-enabled/"
cp "$b/CTestTestfile.cmake" "$q/saved-tests/"
ninja -C "$b" -t commands tower-temporal-execution-tests | tail -1 > "$e/ctest-enabled/entry.link"
cp "$b"/{tower-temporal-execution-tests,tower-temporal-insert-tests} "$e/ctest-enabled/"
sha256sum "$e/production/towerc" "$b/towerc"
test "$(sha256sum < "$e/production/towerc")" != "$(sha256sum < "$b/towerc")"
rg -Fx 'import tests.backend_pointer_fixture;' "$e/ctest-enabled/tower_backend_native.tower"
selector='^tower-temporal-(entry-.*|oracles-.*|file-watch.*|file-frame-.*|file-compile|file-repair|insert|scalar-.*|frame-.*)$'
ctest --test-dir "$q/saved-tests" --show-only=json-v1 -R "$selector" > "$e/registered/tests.json"
ctest --test-dir "$q/saved-tests" --no-tests=error -V -R "$selector" > "$e/ctest-enabled/test.log" 2>&1
cp "$q/saved-tests/Testing/Temporary/LastTest.log" "$e/ctest-enabled/"
cmake -S "$s" -B "$b" -DTOWER_DRIVER_TESTS=OFF -DTOWER_EXECUTION_TESTS=OFF
cmake --build "$b" -j4 --target towerc
cmp "$b/towerc" "$e/production/towerc"
diff -qr "$b/share" "$e/production/share"
cmp "$b/tower_backend_native.tower" "$e/production.backend.tower"
# Replay the generated harness link with the production object restored.
(cd "$b" && bash "$e/ctest-enabled/entry.link")
"$e/production/towerc" "$s/scaffolding/tests/temporal_insert.tower" --library --jobs 1 -o "$e/registered/insert.o"
"$e/production/towerc" --link-executable "$e/registered/insert.o" "$b/guest-host-library.o" -o "$b/tower-temporal-insert-tests"
/usr/bin/time -v -o "$e/registered/time.txt" ctest --test-dir "$q/saved-tests" -V -R "$selector" --no-tests=error --output-junit "$e/registered/junit.xml" >"$e/registered/test.log" 2>&1
cp "$q/saved-tests/Testing/Temporary/LastTest.log" "$e/registered/"
cp "$b"/{tower-temporal-execution-tests,tower-temporal-insert-tests} "$e/registered"
cp -r "$b"/{temporal-file,temporal-file-frame,temporal-scalar} "$e/registered/"
