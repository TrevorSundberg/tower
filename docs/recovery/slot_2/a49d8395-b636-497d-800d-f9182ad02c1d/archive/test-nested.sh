#!/bin/bash
set -eu
W=$1
L=$W/sysroot/usr/lib/x86_64-linux-gnu
export DISPLAY=:91 XAUTHORITY=/run/kinmen-desktop/Xauthority
export XDG_RUNTIME_DIR=$W/run WAYLAND_DISPLAY=tower-hw
export LD_LIBRARY_PATH=$L:$L/weston:$W/linux/lib
export __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json
export VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json
export WESTON_MODULE_MAP="gl-renderer.so=$L/libweston-10/gl-renderer.so;x11-backend.so=$L/libweston-10/x11-backend.so;desktop-shell.so=$L/weston/desktop-shell.so;weston-desktop-shell=$W/sysroot/usr/lib/x86_64-linux-gnu/weston-desktop-shell"
exec "$W/sysroot/usr/bin/weston" --no-config --backend=x11-backend.so --socket=tower-hw --idle-time=0 --width=1024 --height=700
