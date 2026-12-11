rules := $(abspath $(lastword $(MAKEFILE_LIST)))
example := $(dir $(rules))
sources := $(abspath $(example)../../..)
TOWERC ?= $(abspath $(sources)/../build/linux_x64/towerc)
SDK ?= /usr
TARGET ?= x86_64-pc-linux-gnu
JOBS ?= 1
.SUFFIXES:
ifeq ($(TARGET),wasm32-unknown-unknown)
API ?= webgpu
ifneq ($(API),webgpu)
$(error The wasm32 array mip application requires API=webgpu)
endif

webidl_guest := mip.wasm
include $(dir $(rules))../webidl_guest.mk

-include mip.wasm.d
else
.DEFAULT_GOAL := vulkan
include $(dir $(rules))../vulkan_guest.mk
endif
