# Linux FIFO latest-ready device creation, host 11

The Linux owner executable was rebuilt from 58744ad2044a8c74d2da355780cb750a78c4ef7d. It matched the executable from the original drawable captures byte for byte. Its SHA-256 is 8a0541613d016a885aa2293bed9b21d02746a5fe80f8265161b707457f6a7ef7. The parent 415fb1c616225da5449bf7ff455daf90cde26fe5 supplies the window sample. The successor supplies optional latest-ready device extension and feature negotiation.

On NVIDIA Quadro RTX 6000, Linux driver 615.71.10, graphics and present family 0, each of the three observed vkCreateDevice calls enabled VK_KHR_swapchain and VK_KHR_present_mode_fifo_latest_ready. The VkDeviceCreateInfo pNext chain contained VkPhysicalDeviceDynamicRenderingFeatures.dynamicRendering = 1 and VkPhysicalDevicePresentModeFifoLatestReadyFeaturesKHR.presentModeFifoLatestReady = 1 (sType 1000361000). The original stdout listed the mode and pixels. The replay in trace.stdout observes device-create arguments at the executable's Vulkan loader call sites, before forwarding into the loader. These are separate runs on the same host and driver.

The first device exercised an intentional denial for a different mode and had zero swapchain creation calls. The second device created three latest-ready swapchains at 320×200, 384×224 and 1280×800. After detachment, the third device created the final 384×224 swapchain. For each creation the trace shows mode 1000361000 and the same logical device at queue retrieval, swapchain creation and image enumeration. The SDL2 owner completed 244 frames on one window, instance and surface and exited 0. Independent drawable pixel checks passed on all 1,024,000 red and 86,016 green pixels. The trace-run PNGs compared byte for byte with their respective original captures.

In scaffolding/library/graphics/vulkan/presentation_device.tower lines 56–92, the presenter prefers the KHR extension, can select the EXT alias, queries the feature with vkGetPhysicalDeviceFeatures2 and passes both the extension name and queried feature in vkCreateDevice on success. This hardware run exercised the KHR name. In swapchain.tower lines 67–86 and 104–116, a requested latest-ready mode requires membership in the surface list and enabled device capability before vkCreateSwapchainKHR. Khronos specifies the requirement in VUID-VkSwapchainCreateInfoKHR-presentModeFifoLatestReady-10161, https://docs.vulkan.org/refpages/latest/refpages/source/VkSwapchainCreateInfoKHR.html#VUID-VkSwapchainCreateInfoKHR-presentModeFifoLatestReady-10161.

The original Wine Win64 logs under original/ show a surface advertising 1000361000, an unavailable device capability, and exit 1. FIFO and immediate both passed with exit 0 and drawable pixel checks. Native Windows and physical scanout timing remain unverified. The EXT-only path was not exercised.

## Reproduction

On the assigned host the commands were bash run.sh and bash rebuild-linux.sh in the report directory. The debugger ran with one SDL2 owner process on an isolated X11 display. The rebuild used one Tower compiler worker. No performance comparison was made. For another x86-64 Linux host with SDL2, Vulkan, GDB and an X11 display, use the following command on a latest-ready capable device. Red and green PNGs and the window geometry files are from the separate X11 capture commands in run.sh.

```sh
SDL_VIDEODRIVER=x11 gdb -nx -batch -x create-trace.gdb --args ./native-linux-control
```

The source/win64.bundle Git bundle advertises refs/heads/main and requires the Linux producer commit. Inspect the two-file negotiation patch or import that ref into a checkout with the prerequisite. The complete Win64 delivery and build dependencies are documented in the original assignment archive. Run sha256sum -c SHA256SUMS in this packet to verify the members.
