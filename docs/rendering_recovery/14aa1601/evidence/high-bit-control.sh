set -euxo pipefail
q=$PWD; e=$q/evidence; t=$q/control-root
c=$e/production/towerc
mkdir -p "$t/tests/temporal_file_frame"
cp -rs "$q/source/scaffolding/." "$t/" 2>/dev/null
# Replace just the controller link in this disposable mirror with a copy.
f=tests/temporal_file_frame/checks.tower
test -L "$t/$f"
unlink "$t/$f"
sed 's/file.history.calls.data\[1\].result == pattern/(file.history.calls.data[1].result \& 127) == pattern/' "$q/source/scaffolding/$f" > "$t/$f"
diff -u "$q/source/scaffolding/$f" "$t/$f" > "$e/widen/control.diff" || test "$?" = 1
test -s "$e/widen/control.diff"
"$c" "$t/$f" --jobs 1 --cc "$(llvm-config-19 --bindir)/clang" --link "$q/build/temporal-file-frame/ordinary.o" --link "$q/build/temporal-file-frame/framed.o" -o "$e/widen/control"
ulimit -c 0
rc=0
TEMPORAL_FILE="$e/widen/control.image" stdbuf -oL -eL "$e/widen/control" >"$e/widen/control.stdout" 2>"$e/widen/control.stderr" || rc=$?
echo "$rc" > "$e/widen/control.exit"
test "$rc" -ne 0
test "$(od -An -j8 -N1 -tu1 "$e/widen/control.image" | xargs)" = 128
rg 'unsigned byte widening' "$e/widen/control.stderr" "$e/widen/control.stdout"
