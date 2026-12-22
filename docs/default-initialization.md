# Default initialization

Import `tower` to use `default` with an expected type, or `default(Type)` with an
explicit type. Ordinary names and parenthesized type applications resolve the type.
The Tower prelude expands these two forms to `init_bytes(0)` and
`init_bytes(Type, 0)`. A user rule can select another byte pattern for
numeric storage. For example, `init_bytes(context_of().expected_type, 1)`
fills a destination of type `u16[3]` with three values of 257.

In a named struct initializer, `..` supplies the base value from which
explicit fields are updated. The base is evaluated once, before the
explicit fields, and has the struct's expected type. For example,
`{ x: 4, ..default }` starts from zero and `{ x: 4, ..previous }` starts
from the contents of `previous`. A function or imported replacement can
supply the base in the same position.

```tower
import tower;
import library.vector;
var count: u64 = default;
var values: vector(i32) = default;
vector_push(&values, 42);
vector_dispose(&values);
var another = default(vector(i32));
```

Integer and enum values are zero, bool is false, and pointers are null. An enum
need not declare a zero member: Foundation represents that value with an explicit
conversion. Exact typing still applies; `default(u32)` does not convert to i32.
Bare `default` has no independent type. Typed arguments can constrain it during
generic inference, but `identity(default)` alone cannot determine a type argument.

A syntax handle identifies a parser entity. Initialize it with an existing handle
or capture source using the grammar rule for the operand. A repeated capture
comes from the named field of its parent, including when it has no items.

```tower
import tower;
parse Words = '[' $items:Identifier* ']';
var words = syntax(Words, []);
var items: syntax(Identifier*) = words.items;
var retained: syntax() = items;
print(syntax_info(retained).child_count); // 0
```

A complete struct or array declaration initializer constructs its zero state in
the existing destination. `value = default;`, `*pointer = default;`, and
`values[index] = default;` reset complete aggregate storage. The destination is
evaluated exactly once. The operation zeros every byte, including nested storage
and padding, for the selected target layout. It lowers to Foundation address,
sizeof and fill operations, with no allocation or aggregate temporary. Aggregate
reset has void type; it cannot be chained or consumed as an aggregate value.
Scalar assignment retains its usual value result. Parentheses are transparent.

This is raw initialization/reset, not a constructor or ownership operation. A
zero representation may violate a library invariant; keep its initialization
function when required. Resetting an owning object does not release its resources;
dispose them first. No automatic drop, clone, move, bounds check or trap unwinding
is introduced. Use `init_bytes` for a typed numeric destination and `fill` for partial
storage, externally sized buffers and allocation batches.

Scalar defaults and aggregate defaults in local storage work during
`comptime`. For example, a function can initialize a local record with
`default`, assign a captured syntax handle to a field, and return the record.
The returned field keeps the capture's identity. See the
[staged storage rules](tower.md#compile-time-value-goals) for the storage a
stage can read, modify and return.

Checking uses existing declaration queries and worker-owned ECS stages. Named
types/default scalars need no structural coordinator operation; type applications
and array construction use the existing preparation/admission path. Lowering uses
the existing parallel expression jobs. Canonical Foundation contains no default
opcode or surface marker and reparses with the Foundation grammar alone.
