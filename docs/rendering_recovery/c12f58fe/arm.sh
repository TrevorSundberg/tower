#!/bin/bash
set -eu
bash launch.sh "$@" --enable-unsafe-webgpu --enable-webgpu-developer-features --ignore-gpu-blocklist --enable-features=Vulkan,DefaultANGLEVulkan,VulkanFromANGLE --disable-vulkan-surface --use-angle=vulkan
