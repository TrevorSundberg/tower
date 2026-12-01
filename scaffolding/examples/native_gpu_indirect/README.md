# Run the common indirect example on native Vulkan

The executable links the unchanged [common main](../playground_indirect/main.tower) with the [Vulkan frame provider](../../library/graphics/vulkan/gpu_frame.tower). The SDL window owns a Vulkan instance, surface, device, graphics queue, primary command buffer and swapchain. It lends one acquired image to the script. The runner selects physical device index 0 from the configured ICD and prints the selected device, driver and queue families.

## Build and check on Linux x64

Use GNU make, a C linker driver with GNU ld, LLVM 19 tools on PATH, SPIRV-Tools, SDL3 and a Vulkan 1.3 device with dynamic rendering and a graphics/compute queue that can present to the desktop. The surface must support transfer source and either RGBA8 or BGRA8 UNORM. The CPU code uses the checked-in Tower bootstrap and its adjacent runtime. The local shader compiler archive below contains the driver with the vulkan1.1 target.

```bash
set -eu
root=$PWD
out=$root/build/native_gpu_indirect
mkdir -p "$out/shader-compiler"
archive=distributions/f623ce4d-linux-x64.tar.gz
echo "0e8073097e1736c36c250d783c8c88f4ac6d5b0528638ba905d6d2320821fdf5  $archive" | sha256sum -c -
tar -xzf "$archive" -C "$out/shader-compiler"
export SHADER_TOWERC="$out/shader-compiler/towerc"
export PATH="$(llvm-config-19 --bindir):$PATH"
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation
export VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT
make -C "$out" -f "$root/scaffolding/examples/native_gpu_indirect/Makefile" check
```

Set `VK_DRIVER_FILES` to the desired ICD manifest when multiple drivers are present. For an extracted SDK, set `libdir` to its x86-64 library directory and provide its library directories on `LD_LIBRARY_PATH`. `SDL3_LIBRARY`, `VULKAN_LOADER` and `ATOMIC_LIBRARY` can identify separate shared libraries at link time. The check expects an active display. The pinned bootstrap emits the ordinary script as `tower_main`. GNU ld binds the host's `native_gpu_script` callback to that symbol. LLVM combines the unmodified script IR and the provider IR with its O2 pipeline. This selection uses the Linux link recipe.

The shaders come from the Tower [indirect example](../shader_indirect/shaders). The project asset named `draw` maps its `vertex_count`, `flat_vertex` and `flat_fragment` entries to separate validated SPIR-V modules, each exporting `main`. The native manifest in window.tower pins their sizes and SHA-256 values. The flat Vulkan vertex module is 956 bytes. The browser-profile SPIR-V in the shader source directory has a different coordinate conversion.

## Frame contract

The host installs one frame on the SDL window thread. The opaque neutral buffer and pass handles retain their existing Vulkan handle representation. The host lends the asset table, image and command buffer through script execution. The provider owns all per-frame buffers, memory, layouts, pipelines, descriptor pools and readback expectations. Buffer initialization copies the guest bytes during the call and flushes noncoherent uploads. Each bind gets a distinct live descriptor set. The storage descriptor exposes four bytes at offset 256. After dispatch the provider orders the write before both indirect reads and transfer reads.

The script's render pass clears and stores the acquired image and draws using the four u32 words at that byte offset. The draw buffer keeps its prefix and suffix guards. The script explicitly copies the 284-byte packet and registers checks. `gpu_present` records the optional image capture, transitions the acquired image for presentation, submits once and waits for the graphics fence before queueing presentation. It maps completed buffers, invalidates noncoherent ranges and processes the guest's observations in call order before returning. The optional pixel consumer borrows mapped bytes only during that call. The example saves tightly packed RGBA to surface.rgba, swizzling a BGRA surface when needed. The host releases frame allocations after the script returns. Swapchain retirement stays with the window owner. A failed submit or completion establishes device retirement before releasing frame resources.

The CLI's failure callback tears down and exits on a failed recording or readback. This lets the existing void recording ABI stop an unchecked guest before it calls a raw primitive with an invalid handle. Driver failures retain their signed VkResult in the diagnostic. The failure control injects -2 at compute pipeline creation on the real device and fails if the frame reaches queue submission.

The stock run must report `vertex_count=3` and match the CPU fixture's 1,296,000 bytes at 720×450. The SHA-256 is `e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d`. The failure executable must exit 1 and report `VkResult=-2`. The provider currently accepts generated-vertex triangle lists, one color pass, and compute storage at group 0, binding 0. Vertex streams, graphics buffer bindings, the uniform-color shader variant, multi-frame script execution and concurrent window threads remain outside this profile.
