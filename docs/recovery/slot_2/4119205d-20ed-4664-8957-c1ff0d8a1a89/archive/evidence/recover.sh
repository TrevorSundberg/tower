set -euxo pipefail
q=$PWD
t=$q/transport
(cd "$t" && sha256sum -c SHA256SUMS)
cd source
git checkout --detach 56aef337
xz -dc "$t/source.diff.xz" | git apply --index --binary --whitespace=nowarn
test "$(git write-tree)" = 34d499fc41243c0fe1004f0168bd1ec513e5c977
c=$(git hash-object -t commit -w "$t/commit.raw")
test "$c" = 7f421589145ff205ae80707d810edf8859607b73
echo "$c" >> .git/shallow
git checkout --detach "$c"
gzip -dc "$t/b2707b09.patch.gz" | git apply --index --binary --whitespace=nowarn
test "$(git write-tree)" = 00f1d74a2ae564fe72e654275e80e75c57790f87
b=$(git hash-object -t commit -w "$t/b2707b09.commit")
test "$b" = b2707b0953e99e4394f5ea509452bfea5c86f4d9
echo "$b" >> .git/shallow
git checkout --detach "$b"
test -z "$(git status --porcelain)"
j=docs/temporal-opcode-research-journal.md
git diff --binary --full-index --no-renames 42af35a8 cd6fb115 -- . ":(exclude)$j" | git apply --index --binary --whitespace=nowarn
git show "$b:$j" > "$t/ours"
git show "42af35a8:$j" > "$t/base"
git show "cd6fb115:$j" > "$t/theirs"
git merge-file --union -p "$t/ours" "$t/base" "$t/theirs" > "$j"
cat "$t/journal.append" >> "$j"
git add "$j"
test "$(git write-tree)" = 269b08bc0f0ee3c4232b0252060e9b3483d76e1a
m=$(git hash-object -t commit -w "$t/merged.commit")
test "$m" = 6c4c6d35b41a90c16d3a9fa92b454301b44bf55c
git checkout --detach "$m"
git rev-parse HEAD 'HEAD^{tree}'
test -z "$(git status --porcelain)"
test -z "$(git branch --show-current)"
