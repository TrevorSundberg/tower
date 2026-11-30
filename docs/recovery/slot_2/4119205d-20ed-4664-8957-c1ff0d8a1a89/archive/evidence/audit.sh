set -euo pipefail
q=$PWD
e=$q/evidence
s=$q/source
r=$q/prior/evidence
mkdir -p "$e"/{deps,production,transport,elf}
git -C source diff --name-status b2707b09 HEAD > "$e/source-delta.txt"
git -C source diff --full-index --binary --no-renames b2707b09 HEAD | gzip -n > "$e/transport/merged.patch.gz"
cp transport/{journal.append,merged.commit} "$e/transport/"
cp "$r/file-expected.txt" "$e/"
cp -a source/build/native/. "$e/production/"
cp build/{CMakeCache.txt,tower_backend_native.tower,tower_backend_native_targets.tower,tower_driver.tower} "$e/deps/"
cp build/*.d "$e/deps/"
ninja -C build -t commands towerc > "$e/production-build-commands.txt"
git -C source rev-parse HEAD 'HEAD^{tree}' > "$e/source-id.txt"
test -z "$(git -C source status --porcelain)"
git -C source ls-tree -r HEAD > "$e/source-tree.txt"
old="$r/compiler"
new="$q/source/build/native"
for part in prior merged; do
  dir=$new
  if test "$part" = prior; then dir=$old; fi
  (cd "$dir" && find . -type f | LC_ALL=C sort > "$e/$part.list"
   xargs -d '\n' sha256sum < "$e/$part.list" > "$e/$part.sha256")
  readelf -WSl "$dir/towerc" > "$e/elf/$part.sections"
done
cmp "$e/prior.list" "$e/merged.list"
oldbuild=$(head -1 "$old/share/tower/runtime-linux-x64.ll" | cut -d"'" -f2 | xargs dirname)
while IFS= read -r f; do
  if cmp -s "$old/$f" "$new/$f"; then
    echo "identical $f"
  elif [[ $f == *.ll ]]; then
    sed "1s|^; ModuleID = '$oldbuild/|; ModuleID = 'BUILD/|" "$old/$f" > "$q/old.ll"
    sed "1s|^; ModuleID = '$q/build/|; ModuleID = 'BUILD/|" "$new/$f" > "$q/new.ll"
    cmp "$q/old.ll" "$q/new.ll"
    echo "ModuleID-directory-only $f"
  elif [[ $f == ./share/tower/library/temporal_history.tower ]]; then
    git -C source show b2707b09:scaffolding/library/temporal_history.tower > "$q/old.history"
    cmp "$q/old.history" "$old/$f"
    cmp "$s/scaffolding/library/temporal_history.tower" "$new/$f"
    echo "checked-in-source-change $f"
  elif [[ $f == ./towerc ]]; then
    cmp "$old/$f" "$q/path-control-towerc"
    echo "checkout-path-symbols $f"
  else
    echo "unexpected $f"; exit 1
  fi
done < "$e/merged.list" > "$e/delivered-files.txt"
# Include every recorded Tower build depfile from the production build root.
: > "$e/dependencies.tsv"
for d in build/*.d; do
  for p in $(cut -d' ' -f2- "$d"); do
    case $p in
      "$s"/*) rel=${p#"$s/"}
        a=$(git -C source rev-parse "b2707b09:$rel")
        b=$(git -C source hash-object -- "$p")
        test "$a" = "$b"
        printf '%s\t%s\t%s\n' "${d##*/}" "$rel" "$b" >> "$e/dependencies.tsv";;
      "$q/build/"*) printf '%s\tbuild/%s\t%s\n' "${d##*/}" "${p#"$q/build/"}" "$(git hash-object "$p")" >> "$e/dependencies.tsv";;
      *) echo "Unexpected dependency: $p" >&2; exit 1;;
    esac
  done
done
for d in tower-driver.o.d tower-compiler-host.o.d; do
  for v in prior merged; do
    p=build/$d
    test "$v" != prior || p="$r/identity/$d"
    cut -d' ' -f2- "$p" | tr ' ' '\n' | sed -E 's#^.*/(source|build)/#\1/#' > "$e/deps/$v-$d.inputs"
  done
  cmp "$e/deps/"{prior,merged}"-$d.inputs"
done
cmp build/tower_driver.tower "$r/identity/tower_driver.tower"
cp "$q"/{path-control.o,path-control-towerc} "$e/elf/"
cp build/tower-compiler-entities.o "$e/elf/"
cp saved-tests/CTestTestfile.cmake "$e/instrumented/"
cp build/temporal-file-frame/{ordinary.o,framed.o,checks} "$e/"
cp build/temporal-file/watch-checks build/tower-temporal-insert-tests "$e/"
git -C source diff b2707b09 HEAD -- scaffolding/library/temporal_history.tower > "$e/library.diff"
