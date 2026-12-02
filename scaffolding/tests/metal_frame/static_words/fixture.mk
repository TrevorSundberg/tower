# Linux replay only. Populate controls from the pinned Apple evidence (check.sh).
rules := $(abspath $(lastword $(MAKEFILE_LIST)))
fixture := $(dir $(rules))
example := $(abspath $(fixture)../../../examples/shader_compute/static_metal)
.DEFAULT_GOAL := app
include $(example)/Makefile
.DEFAULT_GOAL := app
stubs := $(addprefix $(fixture),Foundation.tbd Metal.tbd System.tbd objc.tbd)
linker := $(shell command -v ld64.lld)
controls := $(addprefix $(CONTROL)/,stock.metallib edited.metallib)

words.metallib: words.metal $(controls) $(rules)
	@set -eu; hash=$$(sha256sum words.metal); case "$${hash%% *}" in \
	    b16178d378aafcbd90bc2621b6a930e1444a991f78ae3eb248bc1ff15fc1b792) v=stock; pin=f45414216fd297db9a40d8daffabf8b43f9bd139034d373a290eb377af29fd3a;; \
	    18d130842e8ebabf74ad3029325cf9005b056cc3c02991e4e24b4d393bdb6ab2) v=edited; pin=f211de6005c4a84c36b0866b4f8281d4277a6eb908e709f6fa482a662902458a;; \
	    *) echo 'No SDK fixture for the generated MSL' >&2; exit 1;; esac; \
	cp "$(CONTROL)/$$v.metallib" "$@.tmp"; \
	printf '%s  %s\n' "$$pin" "$@.tmp" | sha256sum -c - && mv "$@.tmp" "$@"

app: app.o section.o runtime.o words.metallib $(stubs) $(rules) $(linker)
	$(linker) -arch arm64 -platform_version macos 11.0 15.5 -adhoc_codesign -e _main -sectcreate __TEXT __tower_metallib words.metallib $(filter %.o %.tbd,$^) -map app.map -o $@
	@printf '%s: %s\n' '$@' '$^' > app.link.d

-include app.link.d
