# Run and edit both window shaders

Unpack this package on a Linux x86-64 desktop with a Vulkan 1.3 graphics
driver, libLLVM.so.19.1 and SPIRV-Tools on PATH. From the package directory:

```sh
sha256sum -c --quiet SHA256SUMS
./rebuild_shader vertex
./rebuild_shader fragment
./open_fragment --frames 120
```

Edit triangle.tower or color.tower, rebuild the edited stage and reopen the
window. Each rebuild calls the packaged towerc. For example:

```sh
sed -i 's/(index \& 1) \* 4/(index \& 1) * 2/; s/(index \& 2) \* 2/(index \& 2) * 1/' triangle.tower
./towerc triangle.tower --target vulkan1.1 --shader-stage vertex --entry vertex -o triangle.spv
sed -i 's/x \* 65793/x * 197121/; s/bands + 3351057/bands - 6706500/' color.tower
./towerc color.tower --target vulkan1.1 --shader-stage fragment --entry pixel -o color.spv
./open_fragment
```

See README.md for the entry types and instructions to rebuild the window
from window_source. DEPENDENCIES.txt lists desktop libraries.
