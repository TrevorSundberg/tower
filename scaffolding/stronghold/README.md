# Stronghold examples

## When can I write to a borrowed element?

Use a native compiler built from this checkout and set `BUILD` to its
output directory. Stronghold infers the last read in supported array
programs. Save the following as `prices.tower` and run
`"$BUILD/tower" prices.tower --profile stronghold --interpret`.
The array owner schedules cleanup. The reader needs no lifetime
annotation or proof.

```tower
import tower;

var prices = alloc(usize, 2);
if prices != null {
    defer free(prices);
    prices[0] = 17;
    prices[1] = 8;
    var view = &prices[0];
    print(*view);
    prices[0] = prices[1];
    print(prices[0]);
}
```

With successful allocation this prints 17 and 8. A failed allocation
skips the body. Start each edit from the original.

| Edit | What happens |
| --- | --- |
| Move the copy above `print(*view);` | Stronghold stops at the write because a later read still needs element zero. This also holds if both elements contain 17. |
| Instead copy `prices[1] = prices[0];` before the read and finish with `print(prices[1]);` | The write goes to a different element. With successful allocation the program prints 17 twice. |
| Replace just the copy after the read with `prices[0] = 21;` | Stronghold stops at the assignment. The reader is finished, but this form of literal update is unsupported. |

[Copying a reference](../examples/proofs/stronghold_access/copy_reference.tower)
preserves the identity of its element. After a write, use the reference
that made the write or take a fresh address. Copying a reference
does not transfer ownership of the array.

These are automatic checks on the expanded program. A successful build
does not supply a general proof of memory safety. The
[saved-price example](../examples/proofs/README.md#keep-a-price-across-an-inventory-call)
shows how to check a specific caller and its cleanup separately. The
[safety goal](../../docs/research/stronghold-safety-goal.md#claim-to-prove)
describes the guarantee still needed for all admitted programs.

## Try the experimental build profile

From the repository root, run

```sh
"$BUILD/tower" scaffolding/examples/stronghold_counter.tower --profile stronghold --interpret
"$BUILD/tower" scaffolding/examples/stronghold_counter.tower --profile stronghold --interpret-fast
```

The [counter](../examples/stronghold_counter.tower) prints 42. Remove
`= 10` from the declaration to see the compiler explain where the
starting value is missing. Both interpreters check the expanded program
before the first instruction. Fast lowers that same checked graph to
Tower instructions and builds fresh bytecode, skipping the ordinary
CLI's LLVM normalization pass.
Use a separate build for LLVM output. Precompiled bytecode cannot stand
in for source. The Playground runs the example as ordinary Tower.

The [game example](../examples/stronghold_fields.tower) prints 4 and 8.
You can keep an address into a local record while a helper updates a
different field. Try it with `--profile stronghold --interpret`.

```tower
var game: Game = {name_length: 4, score: 7};
var length = &game.name_length;
award_point(&game);
print(*length);
print(game.score);
```

Change `game.score += 1` in the helper to `game.name_length += 1`.
Stronghold points to the call. To keep the old length, save the number
before calling. To read the new one, take the address after the call.
Even writing the old number back counts as a write.

Use integer and boolean fields. Give each field a value by name or
assign it on every path before reading it. Taking its address alone
leaves it uninitialized. To lend the whole record, initialize all its
fields first. A private helper can take one record address and return
`void`. The checker follows writes through nested calls and address
copies. Writing through a copy allows its parent address to resume.
Writing through the parent ends the earlier copy's loan.

For a record with a byte pointer and a length, see
[Pass a byte slice](#pass-a-byte-slice). Other pointer fields, global
records, nested records, raw `default` fills, recursive record loans and
arrays of records still need other rules.
The [field checks and proof boundaries](../../docs/research/stronghold-safety-goal.md#borrowing-one-field)
describe what has been verified.

The [packet example](../examples/stronghold_bytes.tower) prints 0 and
67. The zero is a byte of data. The private helper advances the sequence
number one byte after the address you pass it.

```tower
var packet: u8[4] = {65, 0, 66, 67};
var channel = &packet[1];
advance(&packet[1]);
print(*channel);
print(packet[2]);
```

Change `header[1]` to `header[0]` in the helper. Stronghold points to
the call because it could now change the channel. Pass `&packet[3]`
to the original helper and it would reach beyond the array.

Use a constant index to take the address of a local array element.
A private helper can take one byte address and return a byte, a shared
address into that same array or `void`. Initialize a byte before its
first read. A helper can do the first write. Its caller may read the
byte afterwards if every path back to the caller sets it. For a direct
read with a variable index, see [Look up a byte](#look-up-a-byte).

Try [initializing a packet](../examples/stronghold_initialize.tower).
`prepare` reads the old sequence number at position 1. It always
sets the next number at position 2, even when it wraps. It sets the
flag at position 3 when that number is 1. Remove `packet[3] = 0;` and Stronghold
points to the read that might see an uninitialized flag. You can fix
it by restoring the line or setting the flag on both paths.

Try [returning the start of the payload](../examples/stronghold_view.tower).
Here `payload` skips two bytes. You can save the result and read through
either copy. The original array stays in the caller.

```tower
var packet: u8[6] = {7, 3, 65, 0, 66, 0};
var body = payload(&packet[0]);
var saved = body;
packet[5] = 67;
print(saved[2]);
packet[4] = 90;
```

This prints 66. Move the last assignment before the print and Stronghold
reports a conflict. Both `packet[4]` and `saved[2]` refer to that same byte.
Finish the read first or call `payload` again after the write and read
through the new result. You cannot write through the returned address.

Every path returning a byte address must select the same position in
the argument. A `default` fill still needs more evidence in this rule.
For variable offsets, see [Borrow a subrange](#borrow-a-subrange).
For an index inside a loop, see
[reading part of a packet](#read-part-of-a-packet). See [what the byte check establishes](../../docs/research/stronghold-safety-goal.md#sharing-a-returned-byte-address).

For a separate heap proof, [edit `readback` and run `tower-prove`](../examples/proofs/README.md#check-an-array-program-with-one-command).
Lean and Tower verify the guarded copies and caller in the Foundation
model on both word widths. You can also [check a library before writing its caller](../examples/proofs/README.md#check-a-library-before-writing-a-caller).

To follow a borrow through startup, [use one result as the next length](../examples/proofs/README.md#lend-only-the-open-shelves)
and run `tower-prove` with `--active-entry`.
You can also [save results across calls](../examples/proofs/stronghold_access/delayed.tower).
The startup proof follows each saved word to its print, even if a later
array uses the same heap address.

To [keep a price across an inventory call](../examples/proofs/README.md#keep-a-price-across-an-inventory-call),
save `&prices[0]` before the call and read through that address afterward.
The caller owns one price. The inventory function owns a separate array.
To try five shelves, allocate five words, initialize shelves 0 through 4
in order and check `active <= 5`. With 31 on shelf 4, the call
`active_inventory(5, 4, 0)` copies 31 to shelf 0 if allocation succeeds.
Inside `copy_stock`, keep `shelf.can_transfer(active, source, destination)`
so the guard checks how many shelves are open.

You can name the open count, source or destination. Keep the other two
arguments literal. For example, write `var shelf_id: usize = 4;`
immediately before `print(active_inventory(5, shelf_id, 0));`. Initialize
the local to a literal, leave it unchanged and use it just once.
Stronghold follows the value through the compiler’s temporary.

In the original four-shelf example, replace the inventory print with
`var open_shelves: usize = 3;` followed by
`print(active_inventory(open_shelves, 3, 0));`. With both allocations
granted you get **7** then **17**. Change the initializer to `4` to open
shelf 3. You now get **23** then **17**.

The profile checks one target before execution. Seeing **17** alone
cannot tell you whether the caller read through the saved address.
Run `tower-prove` with `--held-entry` again after each edit. Lean and
Tower check the supplied program and its printed Foundation on both
word widths in a sequential model. They check which argument reads
the copy of the initialized local, even when two arguments have the
same value. Native execution and text formatting remain outside the proof.

Once the caller stores 17, the proof follows
that same live allocation through every modeled heap and borrow step
of the inventory call, even if its allocation fails. A separate check
shows that the borrow can be returned after the call with no pending
operations. In the full program the caller keeps it through the final
read and then releases the storage.

Two independent runs can return different counts and still read 17
through their saved addresses. The comparison applies when both callers
get their price storage and store 17, and both programs pass the model’s
checks for the same exported name. Running the profile exercises one path.

To [check a pointer copy or a reused address](../examples/proofs/README.md#verify-a-top-level-heap-program),
run `tower-prove` with `--infer-heap`. This checks one closed sequence of
heap operations on both target widths, assuming allocation succeeds.
The build profile still requires a scoped owner for heap access.

The profile checks the expanded program even without a Stronghold
import. The driver supplies the target pointer width independently for
every source unit. The checker verifies the program layout and the widths
of stored addresses, callbacks and `usize` values before execution or
lowering. It also checks that each integer literal's bits fit its
declared width. Try the [sample index](../examples/stronghold_unsigned.tower)
and [change flag](../examples/stronghold_conversion.tower) to compare
wrapping arithmetic with checked conversion. The profile currently
covers initialized integer and boolean variables,
direct calls, fixed callbacks and simple control flow. It rejects
operations outside its rules, including most pointer uses. A passing
build does not yet establish the [safety theorem](../../docs/research/stronghold-safety-goal.md).
For a supported example, [replay its operations in Lean](../examples/proofs/README.md#replaying-an-entry-against-foundation).

To try a pointer, [prove a local read and write](../examples/proofs/README.md#prove-a-local-read-and-write).
The example needs no lifetime annotations. The proof runs separately
and covers the exported Foundation model for both pointer widths.

To [copy array elements](../examples/proofs/README.md#own-an-array),
test the allocation against null, schedule cleanup with `defer free(points)`
and initialize each element. The build checker follows the owner through
the copy and final read. This covers one local sequence in the module
initializer. General allocation, resizing and escaping references remain
outside the profile.

To [read prices by index](../examples/proofs/README.md#read-prices-by-index),
write `print(prices[0]);`. The read ends at the print. A subsequent
assignment to this element can proceed if every other reader has
finished. A later print through the array does not renew a saved
reference.

To [save the address of one element](../examples/proofs/README.md#read-a-saved-price),
write `var regular = &prices[0];`. Read it with `print(*regular);`.
Several names may share the element while all of them only read it.

For a [direct assignment](../examples/proofs/README.md#copy-a-price-without-a-helper)
such as `*sale = *regular;`, save references to different elements.
You can keep reading the source and use the destination again after
the copy. Finish using any other name for the destination before
writing. Stronghold infers the last use of each reference.

To [use a reference after a conditional write](../examples/proofs/README.md#use-a-reference-after-a-conditional-write),
keep the name used for the write. Stronghold checks both branches.
After a helper writes through one name, take a new address if you
need a different reference to the same element. You can test a price,
change it and test the updated price without a lifetime annotation.
You can also [take a fresh address inside a branch](../examples/proofs/stronghold_access/local_price.tower)
and read the same price through either name first. Use each new
reference in a read or write before leaving its branch. You can
[write through a local reference](../examples/proofs/stronghold_access/branch_call.tower)
on its first use and read it again after a helper returns. A write
ends the other references to that price, even when the number stays
the same. References to other elements stay usable.

To [choose a sale price](../examples/proofs/stronghold_access/sale_label.tower)
inside a branch, write `*label = *offer;` or `*label = prices[2];`.
Use a different element for the source. After the copy you can
read both the source and the new value through their original names.
You can also print `prices[0]` before and after the write without
naming a second reference. The index must be in bounds on both paths.

For a single comparison, write `if prices[1] < 20 {` or
`if *offer < 20 {`. The read ends at the test. Save the number
first if you want to use that value again after a write. In these
examples the index and the limit are constants. Stronghold checks
the index and whether the reference is still valid even on a path
your current data never takes.

You can also [write directly to an element](../examples/proofs/stronghold_access/trial_price.tower).
Use `prices[0] = *offer;`, `prices[0] = prices[2];` or
`prices[0] = original;` with a number saved before the branch.
Finish using any references to that destination first. Take a
fresh address afterward, even if the write kept the same price.
You can still use references to untouched elements.

To display the old price after the write, copy it first with
`var original = *display;`. You can use `print(original);` inside
either branch or after the comparison. Printing that number does
not read the array again. If you need the new price too, use
`print(prices[0]);` or take a fresh reference.

If only one branch needs the old price, save it there. Both
`var old_label = prices[0];` and `var old_label = *label;` copy a
number. You can print the copy or write it to another element
after changing the original. The name goes out of scope at the
end of the branch. A later branch can use the same name for a
new number.

[Cap a price](../examples/proofs/stronghold_access/capped_price.tower)
uses only indices. When one decision changes `prices[0]`, the next
`if prices[0] < 25` reads the updated price. No reference or local
copy is necessary.

At the [next comparison](../examples/proofs/stronghold_access/price_changes.tower),
a local writer can restore a saved price. When that writer goes
out of scope, take a fresh address after the branch. That address
works whichever path ran.

[Lend a local to a function](../examples/proofs/README.md#lend-a-local-to-a-function)
shows how to pass the address of an initialized local `i32`. A private
reader can load it once and use the number in
[a calculation](../examples/stronghold_score.tower). A private void
function can [reset the number](../examples/stronghold_reset.tower)
or [increment it](../examples/stronghold_increment.tower) with
`*points = *points + 1;`. Stronghold checks the target on every call.
An update gives the helper exclusive access for the read and write.
The caller can use the address again when the helper returns. These
readers and writers cannot pass the address on to another helper.

To [copy a score](../examples/stronghold_copy.tower), give a private
helper two addresses and write `*destination = *source;`. The first
argument grants exclusive access and the second grants read access.
Stronghold follows saved addresses back to their original variables.
For a copy, two names for one variable conflict even if the value
would stay the same. The caller can swap the two roles on the next call.

Two readers can [share one score](../examples/stronghold_shared.tower).
The private helper reads each parameter once in either order and
returns an `i32`. Both reads can refer to the same variable. After
the function returns you can write through either ordinary local address.
See [the example and proof](../examples/proofs/README.md#read-one-variable-twice).
To try shared reads, a copy and exclusive updates together,
[save a score across updates](../examples/proofs/README.md#save-a-score-across-updates).

Stronghold is intended to infer routine facts for you. You do not write
proof terms for ordinary arithmetic, lifetime endings or worker joins.
When a fact cannot be established automatically, the diagnostic names the
conflicting uses and the safe change that would make the operation admissible.

## Can a function read a byte without keeping its address?

In [Read the first byte](../examples/stronghold_first_byte.tower), the
caller lends the address of a local `u8` for just one call. The first
call requests zero bytes and returns before indexing. The second reads
a byte whose value happens to be zero. Change `low` to 42 to see which
result changes.

```tower
fn first_byte(data: u8*, length: usize): u8 {
    if length == 0 { return 0; }
    return data[0];
}
```

Run the example with
`"$BUILD/tower" scaffolding/examples/stronghold_first_byte.tower --profile stronghold --interpret`.
It prints 0, 0 and 128. Try `first_byte(&high, 2)` for the last call.
Stronghold refuses it because one local provides at most one byte.
If you get the length from a caller, test it where you use it.

```tower
if length <= 1 {
    var requested = first_byte(&low, length);
    print(requested);
} else {
    print(99);
}
```

Try `display(3, 2)`. The middle result becomes 99 because the caller
chose that response to a request for two bytes. Stronghold uses the
test to check the call without changing the length. It also recognizes
`length < 2`, or the `else` of `length >= 2`. Test the same `usize`
that you pass. If you save a comparison in a Boolean, branch on it
immediately. Moving other statements between the comparison and the
branch can prevent Stronghold from following it.

The byte count can also be a literal, a local or a copy. When bit zero
of a flag says whether a byte is present, write

```tower
var present = flags & 1;
var saved = present;
present = 2;
var top_bit = first_byte(&high, saved);
```

The saved value is still 0 or 1. Passing `present` on the last line
would fail. Stronghold also notices writes through a pointer to the
count. A write in either branch invalidates the bound after the join.
The comparison applies only on the side that establishes the bound.
In a loop, test the count on each trip, for example with `while n < 2`.
Use a mask only when the protocol uses that bit.

The [rule](byte_reader.tower) follows the resolved private function,
including copies of the parameters. It checks the zero test, the early
return, the single read at index zero and the value returned. Both
paths must pass even if you call the function only with 1. To lend a
single scalar, supply an initialized byte, a `usize` proven to be 0 or 1
and a fresh local for the result. The address may be saved in a local first. The helper
cannot store it, pass it on or write through it. There is no general
slice rule yet. This build check has a [separate model and limited proof
coverage](../../docs/research/stronghold-safety-goal.md#guarded-byte-reads).

## Pass a byte slice

Try [the slice example](../examples/stronghold_slice.tower) with
`"$BUILD/tower" scaffolding/examples/stronghold_slice.tower --profile stronghold --interpret`.
It borrows part of an array without copying the bytes. Import
`library.slice` and use the usual Tower type.

```tower
fn read(view: slice(u8), index: usize): u8 {
    if index >= view.length { return 99; }
    return view.data[index];
}
```

Inside a function you can save the view, then include one more byte
in the original.

```tower
var packet: u8[6] = {7, 3, 65, 0, 66, 67};
var body: slice(u8) = {data: &packet[2], length: 3};
var saved = body;
body.length = 4;
print(read(saved, 3));
print(read(body, 3));
```

The first call returns 99 without touching the trailer. The second
returns 67. Try setting `body.length = 5;`. Only four bytes remain
from `packet[2]`. For a length supplied at runtime, first rule out
values above four. A zero length is fine when the address still points
inside the array.

Keep each view local. Initialize every byte the view could expose.
Use a fresh variable for a whole copy and update fields in the block
that declared the view. Finish using every view that covers a byte
before writing to that byte. The private reader currently needs the
early return above with a constant byte and a single guarded load.
Extracting a pointer and writing through the view remain unsupported.
See [what is proved](../../docs/research/stronghold-safety-goal.md#passing-a-saved-byte-slice).

### Borrow a subrange

Try [the packet example](../examples/stronghold_subrange.tower) with
`"$BUILD/tower" scaffolding/examples/stronghold_subrange.tower --profile stronghold --interpret`.
It imports `library.byte_span` and uses the guarded reader above with
`ByteSpan` as its view type.

```tower
var packet: u8[6] = {7, 3, 65, 0, 66, 67};
var all: ByteSpan = {data: &packet[0], length: 6};
var payload = span_slice(all, 2, 5);
var saved = payload;
packet[5] = 68;
print(read(saved, 1));
```

The payload covers positions 2, 3 and 4. The trailer at 5 can change
because the example has finished using `all`. The read prints the zero
at position 3. Move the example's final write to `packet[3]` before
the read and Stronghold reports a conflict, even if you store zero.

Both bounds can be literals or live `usize` values. The end is exclusive
and clamps to the input length. A start at or beyond that end gives an
empty span. The reader then returns 99 without loading a byte.

You can slice the result again. With a variable start, Stronghold
protects every byte the result could reach. Even a one-byte slice of
that result might reach the last byte of the original span. Only a
slice known to be empty at compile time needs no protection. Finish
using all overlapping views before writing, or use fixed bounds when
you know them.

Run the [window example](../examples/stronghold_window.tower) from
the repository root with
`"$BUILD/tower" scaffolding/examples/stronghold_window.tower --profile stronghold --interpret`.
The profile checks the borrowing rules. The Playground runs
ordinary Tower so you can see how the program executes.

The window starts at `low` and stops before `high` or at the end of
`parent`, whichever comes first. The second slice skips the first
byte and keeps up to two more.

```tower
var row: u8[6] = {7, 3, 65, 0, 66, 67};
var parent: ByteSpan = {data: &row[1], length: 5};
var window = span_slice(parent, low, high);
var pair = span_slice(window, 1, 3);
var suffix = span_slice(pair, 2, 99);
var saved = pair;
var kept = span_slice(saved, 0, 2);
row[1] = 71;
print(read(kept, 0));
print(read(kept, 1));
row[5] = 68;
print(read(suffix, 0));
```

With `low = 3` and `high = 99`, the first read reaches the last byte,
so the three answers are `67 99 99`. Moving the write to `row[5]`
above those reads would conflict with `kept`. The pair contains at most
two bytes, so the suffix starting at 2 is always empty. It can still
be used after that write. With `low = 0` and `high = 3`, the answers
are `65 0 99`. The zero is a byte of the packet. With `low = 0` and
`high = 1`, skipping the first byte leaves nothing, so all three
reads return `99`. Try changing `shifted(3, 99)` to `shifted(2, 99)`.
Now the first two reads return `66` and `67`.

Save each result in a fresh local. Copy it whole and keep its fields
together. Shortening the original span later leaves saved results unchanged.
Stronghold [checks the helper body](slice_return.tower) for the clamp,
empty return and borrowed range. Other functions returning views need
separate checks. The [subrange proof](../../docs/research/stronghold-safety-goal.md#returning-a-subrange)
assumes a valid parent and a complete record of writes.

## Look up a byte

Try [the decoder](../examples/stronghold_lookup.tower) with
`"$BUILD/tower" scaffolding/examples/stronghold_lookup.tower --profile stronghold --interpret`.
It prints 12, 0, 90, 99 and 99. The last two calls pass 3 and the
largest `usize`. Both return before reading the array.

```tower
fn decode(index: usize): void {
    var levels: u8[6];
    levels[0] = 12;
    levels[1] = 0;
    levels[2] = 90;
    if index >= 3 {
        print(99);
        return;
    }
    print(levels[index]);
}
```

The guard limits the read to the first three bytes. Stronghold checks
that every byte from zero through the largest possible index has a
value on every path to the read. Change the guard to `index >= 4` and
byte 3 becomes reachable. Set `levels[3] = 42;` before the guard or
restore the original limit. Removing `levels[1] = 0;` also fails.
Storing zero counts as initialization.

Use a `usize` index and keep it unchanged between the check and
the read. If you change it, even through a pointer, check it again.
For a field encoded in the low bit, `levels[index & 1]` selects
only byte 0 or 1.

## Read from an offset

Try [adding the header size](../examples/stronghold_shift.tower)
with `"$BUILD/tower" scaffolding/examples/stronghold_shift.tower --profile stronghold --interpret`.
If the header takes two bytes and the payload takes three, check the
index before adding two.

```tower
var packet: u8[6];
packet[2] = 65;
packet[3] = 0;
packet[4] = 66;
if index >= 3 { print(99); return; }
print(packet[index + 2]);
```

The addition cannot wrap here. The result is between 2 and 4, so
only those three bytes need values. You can also write `2 + index`
or save the sum in a local. A write to the saved index requires a
new check. When passing a **length** to a reader, initialize the
entire prefix it might use, including its first byte.

A saved address works too. Try [the offset example](../examples/stronghold_offset.tower)
with `"$BUILD/tower" scaffolding/examples/stronghold_offset.tower --profile stronghold --interpret`.
Only the three payload bytes need values.

```tower
var packet: u8[6];
packet[2] = 65;
packet[3] = 0;
packet[4] = 66;
var body = &packet[2];
if index >= 3 { print(99); return; }
print(body[index]);
```

Here `body[0]` means `packet[2]`. Four bytes fit from that address,
but only three have been initialized. Raising the limit to 4 needs a
value in `packet[5]`. Raising it to 5 would read past the end even if
every byte had a value. The header can stay uninitialized.

A shared address returned by a helper is read-only. Keep each byte
unchanged from the call until its last possible read. For example,
after reading `body[index]` with `index < 3`, a later `*body` keeps
the first byte borrowed. You can update the next byte if no further
read through the address or its copies could select it.
An address taken locally can see a write to a neighboring byte made
before the read. Changing the byte it points at through a competing
name invalidates the address.

Use a constant index to take an element's address or write through
an index. For a helper that takes a pointer and a length, see
[Read part of a packet](#read-part-of-a-packet).

### Which neighboring bytes can I change?

[One byte](../examples/stronghold_neighbors.tower) and
[two bytes](../examples/stronghold_between.tower) use the same helper.
It returns the address of the second byte. Saving that address in
`q` keeps the borrow alive. In the second example, the guard leaves
only 0 and 1, so `q[i + 2]` can read `row[3]` or `row[4]`.

```tower
var row: u8[6];
row[3] = 65;
row[4] = 0;
var p = view(&row[0]);
var q = p;
row[2] = 77;
row[5] = 88;
if i >= 2 { print(99); return; }
print(q[i + 2]);
```

Run `"$BUILD/tower" scaffolding/examples/stronghold_between.tower --profile stronghold --interpret`.
The four calls print 65, 0, 99 and 99. Leave out the first assignment to
`row[4]` and Stronghold asks for an initial value. Instead, keep it and
replace `row[5] = 88;` with `row[4] = 0;`. That writes a borrowed byte,
even though its value stays zero. Finish reading before that write.
The editable Playground runs ordinary Tower. Use the command above
to see Stronghold's diagnostics.

## Read part of a packet

Try [the packet reader](../examples/stronghold_prefix.tower). Run
`"$BUILD/tower" scaffolding/examples/stronghold_prefix.tower --profile stronghold --interpret`
to check it locally. The editable Playground runs ordinary Tower.

```tower
fn checksum(data: u8*, length: usize): u32 {
    var total: u32 = 0;
    for (var i = 0 .. length) {
        total += convert(u32, data[i]);
    }
    return total;
}
```

The caller keeps a six-byte packet and passes the address of the third
byte, `packet[2]`.
It checks `if length > 3 { print(99); return; }` before using the
payload. This leaves byte 5 free for a trailer. For length 3 the reader
adds 65, 0 and 66 and returns 131. Length 0 reads nothing. A separate
`last` helper handles the empty case before reading `data[length - 1]`.
It returns 0 for an empty payload in `inspect(0)` and for a real
trailing zero in `inspect(2)`.

Try moving the assignment to `packet[4]` just before the checksum.
`checksum` still needs that byte through `saved`. Finish reading before
writing, or get a fresh address after the write. Changing the
index inside a loop also ends the permission from `i < length`. Test the
new index again before reading.

These private readers take a byte address and an unsigned length, read
from a live local array and return a number. Stronghold checks the
largest possible prefix at the call. Initialize every byte it could read,
even if a particular search stops early. The starting address must be
inside the array even for length zero. See [coverage and limits](../../docs/research/stronghold-safety-goal.md#reading-a-bounded-prefix).

## Return a shared address to the caller

In the [apple sale](../examples/stronghold_apples.tower), `shelf_label`
gives its caller a read-only view of the count. Run this from the repository
root with the native compiler.

```sh
"$BUILD/tower" scaffolding/examples/stronghold_apples.tower --profile stronghold --interpret
```

The program prints 12 and 9. Change the quantity from 3 to 5 to get 12
and 7. You can try the same edit in **Stronghold apple sale** in the
Playground, which runs ordinary Tower. Use the native command above
to check the following edits.

* Move `var before = *label;` below the sale. Stronghold rejects the
  read because the sale changed the count. Save the number before
  the sale, or ask for a new label afterward.
* Try `*label = 9;`. A shared result permits reads only. Finish
  reading through the label and change `apples` directly.
* Copy the label with `var receipt = label;`. The copy keeps the
  same restriction. Even assigning 12 to the original count prevents
  a later read through the old receipt.

This rule covers a direct call to a private function taking one
`i32*` and returning it unchanged, possibly through local copies.
The caller must be a function and the integer must be one of its
initialized locals or parameters. Stronghold checks both arms of an
`if`. When the condition is literally `true` or `false`, only the
chosen arm can affect a later use. A local or a comparison still
requires accounting for both alternatives. Later loop iterations
also count. If the checker cannot tell that two branches
are mutually exclusive across separate tests, it may reject a safe
program. Take a fresh label inside the branch or iteration that needs it.

Returning the address of the helper's own storage, returning through a
callback or exporting this pointer interface is unsupported. Ordinary
local addresses keep their existing write behavior. The profile checks
this rule automatically.

### Prove the apple sale

After [building the proof tools](../examples/proofs/README.md#check-an-array-program-with-one-command),
run this in the same shell from the repository root.

```bash
build/proofs/tower-prove scaffolding/examples/stronghold_apples.tower \
  --returned-entry --lean-bin "$LEAN_BIN"
```

Look for `Returned.verified` in the generated `Proof.lean`. In this
example the caller keeps its count alive while the helper returns.
The label and its copies may be read only while the original loan
still holds. The checker follows the actual operands and rejects a
write before a later use even if the count stays 12. It verifies the
loads, stores, values sent to print and release of the stack slots
in the sequential Foundation model.

The same command works on [a conditional sale](../examples/proofs/stronghold_returned_sale.tower)
and [a loan read in a loop](../examples/proofs/stronghold_returned_loop.tower).
The loop prints 42. Uncomment the assignment to 21. An equal-value
write still expires the old loan before the next copy.

Try [changing a price just before leaving a loop](../examples/proofs/stronghold_returned_break.tower).
The caller reads 21 through a label, sets the price to 8, then takes
`if true { break; }`. It prints 29. Change the guard to `false` and the
loop would read the old label again. Stronghold stops the build before
the program can print. To read the new price on the next visit, move
`var label = forward(&price);` inside the loop, before the read.

The certificate covers one closed program with direct, private,
one-argument calls. The entry must use a returned shared address
and print at least one integer. The proof checks the path taken for
these inputs. Another input requires a new certificate.
See [the proof boundary](../examples/proofs/README.md#prove-a-returned-shared-address)
before relying on the result.

### Prove the same read for every input

[Borrow a page count](../examples/proofs/README.md#prove-a-borrowed-read-for-every-page-count)
uses `--returned-read` to prove a stronger property for a smaller set
of programs. Pass the address of the caller's `i32` to a private
helper that returns it. Read through the result and either return
the number directly for printing or print it in a `void` caller.
The `void` caller can also save the number with
`var copy = *borrow_pages(&pages);` and copy it through more locals.
Each copy must read the previous local. Print the last one and
optionally end with a bare `return;`. Printing `pages` instead gives
the same answer but bypasses the saved number, so this proof fails.

For any 32-bit replacement of the entry literal, the modeled execution
reads that word with permission, prints it once and releases every
stack slot. Only the original call has compiler observations.
This command is separate from profile admission.

### Keep the number after a write

In [the saved page count](../examples/proofs/stronghold_returned_save.tower),
`var saved: i32 = *loan;` copies the number 320. The next line writes
that same number back through the original pointer. This revokes
permission to read through `loan`. The copy stays readable even when
the caller sets `pages` to zero. Moving the read below the first write
makes Stronghold reject the program.

After [building the proof tools](../examples/proofs/README.md#check-an-array-program-with-one-command),
run this command in the same Bash shell from the repository root.

```bash
build/proofs/tower-prove scaffolding/examples/proofs/stronghold_returned_save.tower \
  --returned-save --lean-bin "$LEAN_BIN"
```

For every 32-bit input word in the model, the saved number survives
each write and the caller prints it once. Only the call with 320 has
recorded observations. [Try printing the original variable](../examples/proofs/README.md#keep-a-page-count-after-changing-it)
to see how a program can pass Stronghold and still fail this proof.

## Link two checked source files

On Linux, Windows or macOS, build the [caller](../examples/stronghold_units/main.tower)
and [definition](../examples/stronghold_units/numbers.tower) together.

```sh
"$BUILD/tower" scaffolding/examples/stronghold_units/main.tower \
  --profile stronghold --unit scaffolding/examples/stronghold_units/numbers.tower \
  -o "$BUILD/stronghold_numbers"
"$BUILD/stronghold_numbers"
```

The output is 42. Change the argument type in the caller from `i32` to
`u32`. Stronghold rejects this build because the two files disagree
about the type, even though both integers have the same size.

Each `extern fn` needs exactly one matching export in the checked
sources. Across files linked with `--unit`, use ordinary function names
and plain 32-bit or 64-bit integers. A function can also return `void`.
The driver checks every export, including unused ones, before lowering
any unit. The internal linker receives the generated objects in memory.
External objects, scripts and unit metadata remain unsupported.
The current implementation retains all frontend programs until the
backend finishes, which can increase peak memory.

Even an unused `extern fn` needs a definition. For a single source root,
define the function in the program or remove the declaration.

The profile compares each public declaration in the expanded program
with the compiler's function table. Each must appear once in both
places and refer to the same function. The ordinary walk, including
private callbacks, requires the parameter slots in signature order.
Lowering a slice can allocate its incoming pointer after the index.
The slice reader follows signature order to distinct verified slots,
independently of physical placement. The optional [proof audit](../examples/proofs/README.md#reconstructing-the-checked-program)
also reconstructs the entry and exports from the checker’s visits on
supported single-root programs.

### Public names and the link boundary

Write `export fn write` and call `write` as usual. In Stronghold builds
the compiler adds `tower_stronghold_v1_` to each public function name
before LLVM sees it. This keeps `write` separate from the runtime's
output routine and lets you define your own `abs` without LLVM assuming
the C library's behavior. The prefix is always added, even to names that
already start with it. This changes the Stronghold object and WebAssembly
interface. Rebuild all units together. The entry remains `tower_main`.
Ordinary Tower keeps its existing interface.

Executable builds require a supported target with a bundled runtime and
an internal Tower linker. We trust the compiler installation, LLVM,
the runtime, the target SDK, the linker and the platform loader. They
must reserve this prefix for the checked program. The profile covers
the supplied sources. Relinking an emitted object with other inputs,
replacing symbols at load time or calling exports from foreign code is
outside the check. The native lowering and linking behavior is tested
and remains outside the Lean proofs.

## Run the earlier library checks

Run these commands from the repository root on Linux x64. The checked-in
compiler reads the current grammar and the recorded solver answer.

```sh
cd scaffolding
for example in sum_contract sort_contract row_access
do
  ../bootstrap/linux-x64/tower "examples/$example.tower" --jobs 1 \
    --bedrock "$PWD/bedrock.tower" --foundation "$PWD/foundation.tower" --interpret
done
```

In the Playground, choose **Sum contract**, **Sort contract** or
**Scoped row access**.
The example project includes its checking modules. Code changes in
those modules can change which claims are accepted.

## Borrow two columns

[Scoped row access](../examples/row_access.tower) adds each velocity
to its position and then swaps two halves of a separate buffer.
The output is `12, 24, 36` followed by `3, 4, 1, 2`. Edit
[row_operations.tower](../examples/row_operations.tower) and change
`position: write` to `position: read`. The checker follows the call
to `increment` and points out which column needs write access.

The example supplies disjoint storage directly. For dynamic acquisition,
read [the coordinator contract](access.md) and the
[threaded example and tests](../tests/row_pool.tower).

## Sum the integers from one through a count

[Sum contract](../examples/sum_contract.tower) prints `0`, `1` and
`55`. Try changing `i: u64` to `i: u32`. At the largest input every
counter value passes the guard, including zero after the increment
wraps. You get a diagnostic at the guard before execution.

The recurrence in the example defines a mathematical function local
to the following contract. Its base case gives the initial value.
The [hook](contracts.tower) matches the variables of that recurrence,
the postcondition and the invariant to the parameters and local bindings
of the [checked loop](sum.tower). One pass adds the next term and
advances the counter. The remaining count decreases by one. On exit
the counter is exactly one past the count, so the invariant gives
the postcondition even when the loop never ran.

The instruction that adds the next term operates on machine words.
To justify the mathematical step, [bounds.tower](bounds.tower) builds
three linear inequalities from the initial values, guard and types.
The [linear rule](../library/proof/linear.tower) replays the weights
in [witness.tower](witness.tower) against separate goals for the
counter, preservation of the bound and capacity of the accumulator.
Changing a weight or the request invalidates the certificate. A solver
verdict alone cannot discharge an inequality.

## Keep duplicates when sorting

[Sort contract](../examples/sort_contract.tower) prints `-5`, `-1`,
`1`, `1` and `4`. Change `<=` to `<` in `sorted` to see why strict
order conflicts with preserving every item of `[1, 1]`.

The [declaration](sorting.tower) supplies the implementation for this
specific sorting contract. The [checker](passes.tower) inspects the
two loops, reads, signed comparison and exchanges, including both store
addresses. A pass leaves the greatest remaining element at the start
of the ordered suffix. [order.tower](order.tower) checks the finite
induction cases after mapping each number to the bit indicating whether
it exceeds an arbitrary threshold. A reversed pair would stay reversed
at the lower value's threshold. The two output bits have the same sum
as the two input bits at every threshold.

The caller's `verify` block checks the actual callee and the guarded
claim about its first two elements. In executable Foundation that
block contains just the call and its argument temporary. The module
listing can still contain unused checking functions.

## Scope and audit

These are specialized rules for the two programs in §3.1. They reject
unsupported recurrences, lowered loops and claim shapes. The checker
trusts the typed Foundation graph, Tower's staged evaluator, the
unfolding and induction rules above and the correspondence between
the checked instructions and those rules. It does not yet produce
a general HOL derivation for an arbitrary function body. The list
view must point at valid initialized storage disjoint from its own
descriptor for the entire call. The syntax `read` and `write` here
describes that contract. Scoped row borrowing and access enforcement are
implemented here. General-purpose inference for arbitrary pointers,
collections and foreign interfaces remains a later roadmap requirement.

The Linux parser test suite runs the two examples, rejects
[invalid contracts](../tests/contracts/invalid_test.tower) and checks
[altered records](bounds_test.tower) offline. In the
[proof build](../examples/proofs/README.md#run-the-checks), build
`tower-selected-test-count` and run `ctest --test-dir build/proofs
--no-tests=error -R '^tower-contract-' --output-on-failure`.

Only the optional recorder links Z3. To audit the record, use Z3
4.8.12.0 and Clang 19. From the repository root run

```sh
cd scaffolding
out=$(mktemp -d)
../bootstrap/linux-x64/tower tools/record_contract.tower --jobs 1 \
  --bedrock "$PWD/bedrock.tower" --foundation "$PWD/foundation.tower" \
  --library --emit object -o "$out/record.o"
clang-19 "$out/record.o" -lz3 -o "$out/record"
"$out/record" "$out/witness.tower"
cmp stronghold/witness.tower "$out/witness.tower"
```

The recorder checks the answer before opening the output. Preserve
the solver identity, complete request and response together. A change
to the solver or the query needs an explicit review and new replay.
