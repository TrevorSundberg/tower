rules := $(abspath $(lastword $(MAKEFILE_LIST)))
pong_dir := $(dir $(rules))
repo := $(abspath $(pong_dir)../../..)
TOWERC ?= $(repo)/bootstrap/linux-x64/towerc
LIBDIR ?= /usr/lib/x86_64-linux-gnu
xlibs := $(addprefix $(LIBDIR)/,libX11.so.6 libX11-xcb.so.1 libxcb.so.1 libxcb-present.so.0)
entries := $(abspath linux_main linux_checks)

.PHONY: all check
.DELETE_ON_ERROR:
all: $(entries)
check: all
	$(TOWERC) --test $(pong_dir)platform_session_test.tower --jobs 1 --test-details
	$(TOWERC) --test $(pong_dir)game_test.tower --jobs 1 --test-details
	timeout 10 ./linux_checks

$(abspath linux_checks): xlibs += $(LIBDIR)/libXtst.so.6
$(abspath linux_checks): $(LIBDIR)/libXtst.so.6
$(entries): $(CURDIR)/%: $(pong_dir)%.tower $(TOWERC) $(rules) $(xlibs)
	$(TOWERC) $(pong_dir)$*.tower --jobs 1 $(NATIVE_FLAGS) $(addprefix --link ,$(xlibs)) --depfile $@.d -o $@

-include $(addsuffix .d,$(entries))
