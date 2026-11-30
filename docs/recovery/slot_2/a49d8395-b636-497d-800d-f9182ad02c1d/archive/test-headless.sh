#!/bin/bash
set -eu
W=$1
L=$W/sysroot/usr/lib/x86_64-linux-gnu
unset DISPLAY XAUTHORITY
export XDG_RUNTIME_DIR=$W/run WAYLAND_DISPLAY=tower-hw
export LD_LIBRARY_PATH=$L:$L/weston:$W/linux/lib
export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json
export VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json
export WESTON_MODULE_MAP="gl-renderer.so=$L/libweston-10/gl-renderer.so;headless-backend.so=$L/libweston-10/headless-backend.so;desktop-shell.so=$L/weston/desktop-shell.so;weston-desktop-shell=$W/sysroot/usr/lib/x86_64-linux-gnu/weston-desktop-shell"
exec "$W/sysroot/usr/bin/weston" --no-config --backend=headless-backend.so --use-gl --socket=tower-hw --idle-time=0 --width=1024 --height=700
