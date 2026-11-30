#!/usr/bin/env bash
set -euo pipefail
q=$PWD/.qual
out=$q/report/${1:?new report name}
mkdir "$out"
export WINEPREFIX="$q/prefix" WINEARCH=win64 WINEDEBUG=+loaddll
export WINEDLLPATH="$q/wine/usr/lib/x86_64-linux-gnu/wine" WINESERVER="$q/wine/usr/lib/wine/wineserver64"
export WINELOADER="$q/wine/usr/lib/wine/wine64" LD_LIBRARY_PATH="$q/wine/usr/lib/x86_64-linux-gnu"
export SDL_VIDEO_DRIVER=windows WINEDLLOVERRIDES="vulkan-1=n"
export VK_DRIVER_FILES="C:\placement\vk_swiftshader_icd.json" SDL_VULKAN_LIBRARY="C:\placement\vulkan-1.dll" VK_LOADER_DEBUG=driver
unset VK_ICD_FILENAMES
export DISPLAY=:175 XAUTHORITY="$q/xauth"
test ! -e /tmp/.X11-unix/X175
cd "$out"
touch "$XAUTHORITY"
xauth add "$DISPLAY" . "$(mcookie)"
Xtigervnc "$DISPLAY" -geometry 1440x900 -depth 24 -rfbport -1 -rfbunixpath rfb.sock -rfbunixmode 0600 -localhost -SecurityTypes None -nolisten tcp -auth "$XAUTHORITY" >vnc.log 2>&1 & xp=$!
wm= app=
cleanup() {
    rc=$?
    if [[ -n $app ]]; then kill "$app" 2>/dev/null || :; wait "$app" || echo "game stopped $?" >>status; fi
    "$WINESERVER" -k || echo "server stop $?" >>status
    "$WINESERVER" -w
    if [[ -n $wm ]]; then kill "$wm"; wait "$wm" || echo "openbox stopped $?" >>status; fi
    kill "$xp" 2>/dev/null || :; wait "$xp" || echo "Xvnc stopped $?" >>status
    echo "harness_exit=$rc" >>status
    exit "$rc"
}
trap cleanup EXIT
for i in {1..100}; do xdpyinfo >/dev/null 2>&1 && break; sleep .1; done
xdpyinfo >xdisplay
openbox >openbox.log 2>&1 & wm=$!
mkdir -p "$WINEPREFIX"
"$WINESERVER" -p600
run() {
    local name=$1 expected=$2 rc=0
    shift 2
    echo "$name: $*" >>commands
    timeout 100 "$WINELOADER" "$@" >"$name.stdout" 2>"$name.stderr" || rc=$?
    echo "$name exit=$rc expected=$expected" >>status
    [[ $rc == "$expected" ]]
}
run init 0 cmd /c ver
run register_driver 0 reg add "HKLM\Software\Khronos\Vulkan\Drivers" /v "C:\placement\vk_swiftshader_icd.json" /t REG_DWORD /d 0 /f
game="C:\placement\tower_vulkan_window.exe"
probe="C:\placement\window_probe.exe"
run listing 0 "$game" --list-display-modes
run oracle 0 "$q/prior/windows/mode_oracle.exe"
diff <(tail -n+3 listing.stdout) <(sed '/^win32_device=/d' oracle.stdout)
run baseline 0 "$probe" --outputs
id=$(tr -d '\r' <baseline.stdout | awk '/^output_id=/{split($1,a,"=");print a[2];exit}')
run plan 0 "$probe" --plan-display "$id"
timing=$(tr -d '\r' <plan.stdout | sed -n 's/^request=//p')
tr -d '\r' <listing.stdout | rg -Fx -- "--exclusive $timing"
read -r -a timing_args <<< "$timing"
for tag in desktop exclusive missing default; do
    run "$tag-before" 0 "$probe" --outputs
    cmp baseline.stdout "$tag-before.stdout"
    xrandr > "$tag-before.xrandr"
    if [[ $tag == missing ]]; then
        run missing 1 "$game" --desktop --display 4294967295 --frames 3
        rg '^requested display ID unavailable' missing.stdout
        if rg -q '^first frame presented|^swapchain_display=|^presented_frames=' missing.stdout; then exit 1; fi
    else
        args=()
        case $tag in desktop) args=(--desktop --display "$id");; exclusive) args=(--exclusive "${timing_args[@]}" --display "$id");; esac
        echo "$tag: $game ${args[*]} --frames 480" >>commands
        "$WINELOADER" "$game" "${args[@]}" --frames 480 >"$tag.stdout" 2>"$tag.stderr" & app=$!
        for i in {1..600}; do rg -q '^first frame presented' "$tag.stdout" && break; kill -0 "$app"; sleep .04; done
        rg '^first frame presented' "$tag.stdout"
        rg -i 'libvulkan|nvidia|SDL3.dll|winevulkan|swiftshader|vulkan-1.dll' "/proc/$app/maps" > "$tag-maps"
        run "$tag-during" 0 "$probe" --outputs
        xrandr > "$tag-during.xrandr"
        run "$tag-processes" 0 winedbg --command 'info proc'
        pid=$(awk 'tolower($0) ~ /tower_vulkan_window.exe/ {print $1}' "$tag-processes.stdout")
        [[ $pid =~ ^[0-9a-fA-F]+$ ]]
        cmd=--placement-fullscreen; if [[ $tag == default ]]; then cmd=--placement-window; fi
        run "$tag-hwnd" 0 "$probe" "$cmd" "$((16#$pid))"
        wait "$app"; app=
        echo "$tag exit=0" >>status
        rg '^presented_frames=480' "$tag.stdout"
    fi
    run "$tag-after" 0 "$probe" --outputs
    cmp baseline.stdout "$tag-after.stdout"
    xrandr > "$tag-after.xrandr"
    cmp "$tag-before.xrandr" "$tag-after.xrandr"
    run "$tag-final-list" 0 "$game" --list-display-modes
    cmp listing.stdout "$tag-final-list.stdout"
done
