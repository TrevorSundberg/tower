### Protect checked module inputs during SPIR-V output

Rendering replayed the Linux development driver from 5a4a9eb2 using two small
source files. The root imports implementation.tower. When either the shader
output or its depfile named that import, the compiler returned zero and
replaced the source. Both reproductions used disposable copies. A regular
compile into separate files matched all three accepted GPU modules.

The driver now checks existing destinations against the frontend's retained
input list before starting the assembler. It reuses the Linux statx
device/inode comparison used by native Tower tools. The regression checks the
import, prior shader and prior depfile after each refusal. Its manager-built
executable failed on the original compiler and confirmed the first overwritten
file matched mix.spv. The changed Linux units and the Windows and macOS host
stubs compiled individually. The repaired full compiler build and end-to-end
regression belong to the reserved worker. The published bootstrap is unchanged.

### Rebuilding the checked-output fix on Linux x64

Slot 11 restored cd4b3472's verified source bundle over a580e70a and
fast-forwarded the retained checkout from 5a4a9eb2 to d941d739. The
5a4a9eb2 development compiler returned zero in two separate runs on disposable
input copies. The shader destination replaced the
import with the exact mix_word module, and the depfile destination replaced
it with the Ninja rule. The new check_driver failed on that compiler.
The documented pinned-bootstrap native build at d941d739 completed all
51 actions and passed the same check_driver.

Both sanitizer configurations then failed to compile instrument_llvm.tower
at line 85. Tower imports expose a defining module's own declarations.
Moving tool_output_distinct into tool_file_identity_linux had removed it
from the interface of tool_files_posix, also used by packaging and linker
tools. A forwarding function in the original module calls the implementation
through a qualified import. Compiling instrument_llvm.tower with the
reviewed compiler then succeeded. Only the instrumentation tool's source
visibility is involved in this build failure.
