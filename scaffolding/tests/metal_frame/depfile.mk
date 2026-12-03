# Loaded alongside shaders.mk in the private Linux build directory.
depfile_recipe := $(abspath $(lastword $(MAKEFILE_LIST)))
package_depfile.o: $(dir $(depfile_recipe))package_depfile.tower $(depfile_recipe) $(tc)
	$(tc) $< --jobs 1 --library --foundation $(sources)/foundation.tower --depfile $@.d -o $@

package_depfile: package_depfile.o translate_runtime.o $(host_runtime) $(startup) $(tc) $(depfile_recipe)
	$(tc) --jobs 1 --link-executable package_depfile.o translate_runtime.o --sysroot $(SYSROOT) -o $@
	@printf '%s: %s\n' '$@' '$^' > $@.d

-include package_depfile.o.d package_depfile.d
