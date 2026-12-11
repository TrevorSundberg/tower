# Where LLVM drops the unused setting

The published bootstrap on main 1d7bdacd0 compiled the original left and right
entry modules on Linux x64 with one worker. Each of the six objects linked and
ran. For the edit that changed only left.unused from 4 to 9, raw LLVM changed
one i32 store. The optimized LLVM, object bytes and stdout stayed identical.
Changing left.value from 3 to 5 also changed the value passed to tower_print
in the optimized LLVM, the object bytes and the output. Neither edit changed
any of the four products of the independent right entry.

The retained unit's current raw LLVM comparison runs before the optimizer
eliminates the unused store. A source-level Temporal consumer for the emitted
object must account for the elimination, while the formatter must still see the
changed setting. All exact digests and both actual LLVM diffs are beside this
file. This is a localization of the redundant emission, not a new reuse rule.
