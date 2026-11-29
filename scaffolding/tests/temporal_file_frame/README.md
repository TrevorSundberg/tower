# File-backed properties on a borrowed history frame

Build the guest twice with the Linux x64 driver that supports
`tower.temporal.frame.v1`. From the checkout root, using a scratch directory
for the file that the fixture overwrites, run

```sh
set -eu
export PATH="$(llvm-config-19 --bindir):$PATH"
c=build/native/towerc
g=scaffolding/tests/temporal_file_frame
b=$(mktemp -d)
"$c" "$g/guest.tower" --library --jobs 1 -o "$b/ordinary.o"
"$c" "$g/guest.tower" --library --jobs 1 \
  --execution-profile scaffolding/tests/temporal_frame/execution.profile \
  --raw-ir "$b/framed.ll" -o "$b/framed.o"
"$c" "$g/checks.tower" --foundation scaffolding/foundation.tower --jobs 1 \
  --link "$b/ordinary.o" --link "$b/framed.o" -o "$b/check"
TEMPORAL_FILE="$b/image" "$b/check"
```

Success prints 42 and one trace per accepted edit. Digits 1–4 denote the
properties at file offsets 0, 8, 24 and the length word. Digits 5 and 6
denote sum and triple. The controller records each dispatch in order.
On the balanced edit the trace is 125 and the sum stays 89. Appending and
truncating a zero byte each give 456. The ordinary object starts fresh from
the file image for each comparison of returned words and all 24 effect bytes.
The explicit-hook sample supplies an independent direct calculation.

The seventh callback exercises rollback. Changing the first byte to '#'
changes its second read address during replay. Rejection after six earlier
dispatches must preserve the old revision, words and bytes. A valid retry
uses the same committed revision.

The byte reader puts its input in the low byte of a zeroed private word.
On this profile a checked `convert(u32, *source)` emits an out-of-range
trap call even for an unsigned byte. The profile checks calls before
optimization and rejects that form. The little-endian representation here
matches the profile's x86-64 target.
