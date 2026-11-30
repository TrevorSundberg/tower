#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
app=$(realpath "$1")
log=$(realpath -m "$2"); mkdir -p "$log"
tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT
c=$app/Contents
for arch in arm64 x86_64; do
    for name in TowerVulkanWindow SDL3 libvulkan.1.dylib libMoltenVK.dylib; do
        case "$name" in
            TowerVulkanWindow) binary=$c/MacOS/$name;;
            SDL3) binary=$c/Frameworks/SDL3.framework/SDL3;;
            *) binary=$c/Frameworks/$name;;
        esac
        llvm-lipo-19 "$binary" -verify_arch x86_64 arm64
        thin=$tmp/$name
        llvm-lipo-19 "$binary" -thin "$arch" -output "$thin"
        prefix=$log/$arch-$name
        llvm-otool-19 -l "$thin" >"$prefix.commands"
        llvm-otool-19 -L "$thin" >"$prefix.libs"
        llvm-readobj-19 --file-headers "$thin" >"$prefix.header"
        llvm-objdump-19 --macho --exports-trie "$thin" | awk '/^0x/ {print $2}' | sort -u >"$prefix.exports"
        test -s "$prefix.exports"
        if [[ $name == TowerVulkanWindow ]]; then
            llvm-nm-19 -um "$thin" >"$prefix.binds"
            llvm-nm-19 -uj "$thin" >"$prefix.imports"
            grep -F 'FileType: Executable' "$prefix.header"
            grep -F 'path @executable_path/../Frameworks ' "$prefix.commands"
            grep -F '@rpath/libvulkan.1.dylib (' "$prefix.libs"
            grep -F '@rpath/SDL3.framework/Versions/A/SDL3 (' "$prefix.libs"
        else
            grep -F 'FileType: DynamicLibrary' "$prefix.header"
            llvm-otool-19 -D "$thin" >"$prefix.install-name"
        fi
        while read -r needed; do
            case "$needed" in
                @rpath/*) test -f "$c/Frameworks/${needed#@rpath/}" ;;
                /usr/lib/*|/System/Library/Frameworks/*) ;;
                *) echo "Unexpected dependency $needed" >&2; exit 1;;
            esac
        done < <(awk 'NR>1 {print $1}' "$prefix.libs")
        rcodesign extract code-directory "$thin" > "$tmp/directory"
        page_size=$(awk '$1=="page_size:" {print $2+0}' "$tmp/directory")
        kind=$(awk '$1=="digest_type:" {gsub(/,/,"",$2); print tolower($2)}' "$tmp/directory")
        # The Intel SDL primary uses SHA-256 on this pinned distribution.
        test "$kind" = sha256
        sed -n '/code_digests: \[/,/^    \],/p' "$tmp/directory" | sed -nE 's/^ +([a-f0-9]{64}),$/\1/p' >"$tmp/stored"
        test -s "$tmp/stored"
        rcodesign compute-code-hashes --hash "$kind" --page-size "$page_size" "$thin" >"$tmp/actual"
        cmp "$tmp/stored" "$tmp/actual"
        if [[ $name == TowerVulkanWindow ]]; then
            grep -q 'ADHOC' "$tmp/directory"
            for rel in Info.plist _CodeSignature/CodeResources; do
                sum=$(sha256sum "$c/$rel" | cut -d' ' -f1)
                grep -F "$sum" "$tmp/directory"
            done
        fi
        printf 'checked %s %s %s code pages, %s-byte pages\n' "$arch" "$name" "$(wc -l <"$tmp/stored")" "$page_size"
    done
    for group in SDL3:SDL libvulkan.1.dylib:vk; do
        lib=${group%:*}; symbol=${group#*:}
        grep "^_$symbol" "$log/$arch-TowerVulkanWindow.imports" | sort -u >"$tmp/required"
        comm -23 "$tmp/required" "$log/$arch-$lib.exports" >"$tmp/missing"
        test ! -s "$tmp/missing"
        echo "$arch $lib $(wc -l <"$tmp/required") required symbols exported"
    done
    grep -x '_vk_icdGetInstanceProcAddr' "$log/$arch-libMoltenVK.dylib.exports"
    grep -x '_vk_icdNegotiateLoaderICDInterfaceVersion' "$log/$arch-libMoltenVK.dylib.exports"
done
python3 - "$c" <<'PY'
import hashlib,json,os,pathlib,plistlib,sys
c=pathlib.Path(sys.argv[1]); plist=plistlib.loads((c/'Info.plist').read_bytes())
assert plist['CFBundleExecutable']=='TowerVulkanWindow' and os.access(c/'MacOS'/plist['CFBundleExecutable'],os.X_OK)
assert plist['CFBundlePackageType']=='APPL' and plist['LSMinimumSystemVersion']=='12.0' and plist['NSHighResolutionCapable']
manifest=c/'Resources/vulkan/icd.d/MoltenVK_icd.json'; icd=json.loads(manifest.read_bytes())['ICD']
assert icd['is_portability_driver'] and (manifest.parent/icd['library_path']).resolve(strict=True)==(c/'Frameworks/libMoltenVK.dylib').resolve(strict=True)
for root in [c,c/'Frameworks/SDL3.framework/Versions/A']:
    entries=plistlib.loads((root/'_CodeSignature/CodeResources').read_bytes())['files2']
    for name,record in entries.items():
        path=root/name
        if 'hash2' in record: assert hashlib.sha256(path.read_bytes()).digest()==record['hash2'],name
        elif 'symlink' in record: assert os.readlink(path)==record['symlink'],name
        else: assert path.exists() and 'cdhash' in record and 'requirement' in record,name
    print(root.name, len(entries), 'resource records checked')
PY
