#!/bin/bash
set -eu
export ICD=/etc/vulkan/icd.d/nvidia_icd.json WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 RENDERER=gles2
exec bash "$(dirname "$0")/go-workspace.sh" "$@"
