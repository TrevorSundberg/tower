# The checked-in application bootstrap predates shader symbol requests.
SHADER_TOWERC ?= $(abspath compiler/tower-linux-x64/towerc)
$(abspath compiler/tower-linux-x64/towerc): $(sources)/../distributions/tower-linux-x64-0323b8ae.tar.gz
	mkdir -p compiler
	tar -xzf $< -C compiler
	cd compiler/tower-linux-x64 && sha256sum -c SHA256SUMS
	touch $@
