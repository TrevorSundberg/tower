# Runtime IDE script import watches

The retained service owns lexical module identity, import discovery and its last
accepted source images. One event-loop owner drives a `ScriptWatch`. Linux
notifications, native polling and browser VFS messages all reach
`script_push`. Only `script_flush` calls the service. The implementation and
the independent splice consumer are in the [controller](../scaffolding/library/script_watch.tower)
and the [fixture](../scaffolding/tests/script_watch_consumer.tower).

## Service integration

1. Default-initialize a controller at a stable address. Assign a nonzero key
   to each resolved lexical path, including missing imports. Repeated imports
   of the same path share a key. Two paths with the same basename get separate
   keys. Issue an increasing epoch when requesting a dependency set. Present
   that request's original epoch to `script_dependencies` when its result
   arrives. On Linux use `script_linux_dependencies` on the enclosing set.
2. Once accepted, take `script_ticket`. For a key the running service already
   retains, call `script_seed` before its first observation with that service
   image, presence and revision. This copies a baseline without calling the
   service. The first equal disk read then produces zero edits. Tag each message with
   the epoch it was issued under. Within a continuing key's lifetime use
   strictly increasing source revisions for different observations. Replaying
   identical bytes at the same revision is idempotent. A conflicting replay
   returns `Invalid`. Lower revisions and retired tickets return `Stale`.
   Reconfiguration preserves accepted and queued bytes for surviving keys.
   Removing a key drops its watch state. The service owns retirement of that
   key's retained input. A reintroduced key starts from `Unknown`.
3. Supply monotonic owner time in one unit to the push and flush calls.
   One host tick can collect multiple observations. Call `script_flush`
   after a successful collection, including an idle tick. Pass a quiet interval
   in the same unit and retry `Waiting` at the deadline. New bytes restart
   the interval. An equal image only advances the source watermark. A burst
   ending at the accepted bytes yields no edit. Each image is a complete
   counted byte sequence and can contain embedded NULs.
4. Give `script_flush` a typed service pointer, a cumulative diff allocation
   limit and a callback of type
   `function(bool, T*, ScriptWatchTicket, ScriptEdit*, usize)`. The callback
   receives one row per changed key in dependency-set order. Each row carries
   its revision, prior/current presence and the counted before/after images.
   The canonical diff's `changes` refer to offsets in those two images. Apply
   their replacement bytes from the after-image and account for shifted offsets
   when splicing. A missing file and a present zero-length file have different
   presence even when both have zero byte ranges. The service may publish
   diagnostics for a missing import and keep its subscription alive.
5. Commit the whole source batch and return true, or return false while
   retaining the service's previous source state. A compile diagnostic can
   coexist with accepted input. Only a successful callback promotes the
   controller's pending bytes. On `Rejected`, `Limit` or `Memory` the
   coordinator can retry without another filesystem event. The callback
   borrows read-only views through return. Join any service jobs that borrow
   those views before returning. Apply a resulting dependency-set change on
   the next owner turn. Mutating the watch from inside submission returns
   `Busy`.
6. Stop producing work, serialize cancellation on the same owner, then drain or
   detach host messages before freeing its storage. `script_cancel` discards
   queued edits and remembers the retired epoch. A delayed VFS message to
   the still-live receiver returns `Stale`. Keep the receiver address valid
   through the last delivery and use a fresh epoch on reopen. The Linux owner
   uses `script_linux_cancel` to close every watch as well.

The service-facing API assumes a single caller thread and has no background
jobs. The event loop supplies ticks and the debounce timer. The controller
keeps two reusable buffers per observed key, accepts counted snapshots by copy
and holds diff scratch only during flush. Key lookup scans the dependency
list. Set reconciliation has quadratic worst-case cost in the number of keys.
Measurements in the journal cover a single key.

## Selecting an input boundary

| Host | Integration |
| --- | --- |
| Linux x86-64 | Lend immutable parent and basename strings in `ScriptLinuxPath` rows through set replacement or cancellation. Call `script_linux_pump` with a newer revision, one scratch buffer and its size including one overflow byte. Pump at startup, when a watch fd becomes readable, and periodically while a parent is missing. After a lost parent, `Waiting` requests another pump to open the current path. Each new subscription arms before its first snapshot. Each sample opens the lexical parent after arming and releases its directory descriptor after the read. A replacement during a sample can leave another event for the next pump. |
| macOS, Windows, or Linux polling | Enumerate the selected keys each polling tick. Call `script_poll_path` with the exact path, a fresh revision and a byte limit. Use `host.driver_input_windows` on Windows. On Linux and macOS use `host.driver_input_posix`, the matching `host.driver_file_*` and `host.driver_stat_*` modules for the target ABI. Windows uses the existing ANSI path convention and shares read, write and delete access. A regular-file open and counted read occur on each tick. |
| Browser | Import `host.script_watch_vfs` in the service's Wasm instance. Its `script_vfs_push(owner, epoch, key, revision, now, present, pointer, length)` export takes i64 arguments as JS BigInts. Copy payload bytes into reachable instance memory before calling. The bytes can be reused immediately after return. A deletion carries false and zero length. The host schedules a flush after the quiet interval. |

On Linux a directory symlink in a subscribed lexical parent also gets a
mark on the link itself. Replacing that link wakes the queue even when the
former target stays in place. On rearm the collector follows the current
parent and samples the subscribed names. Equal bytes keep the service idle,
including when the new directory inode differs. An independently subscribed
path to the old directory still receives its own edits.

The native backends read one opened regular file to EOF. Rename-over-target
preserves that observation. Concurrent in-place writes can race the read.
A multi-file batch contains independently observed images. `Io` reports an
open/read/close failure, `Limit` an oversized input or exhausted diff budget.
Hold publication on a failed collection and retry the collection. A Linux
descriptor-close error during set replacement reports `Io` after installing
the new epoch. Its source rows and string loans then belong to the new set.

The native Linux selections are registered under CTest label `script-watch`
with `TOWER_EXECUTION_TESTS`. The portable check needs a fresh working
directory. For an Apple silicon receipt, link the evidence packet's
`poll-mac.o` and `mac-runtime.o` with the native system compiler, run the
executable in that directory and record its exit status. The Windows fixture
is `poll.exe`. It uses Win32 replacement and the counted polling backend.
