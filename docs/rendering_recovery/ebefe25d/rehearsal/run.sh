#!/usr/bin/env bash
set -eu
d=$PWD/build/monitor
ev=$d/evidence/rehearsal
export LD_LIBRARY_PATH="$d/linux/tower-vulkan-window/lib:$d/tools/usr/lib/x86_64-linux-gnu"
cd "$d/linux"
export DISPLAY=:287 XAUTHORITY=$PWD/auth SDL_VIDEO_DRIVER=x11
test ! -e /tmp/.X11-unix/X287
touch "$XAUTHORITY"
xauth -f "$XAUTHORITY" add "$DISPLAY" MIT-MAGIC-COOKIE-1 "$(mcookie)"
Xvnc "$DISPLAY" -auth "$XAUTHORITY" -nolisten tcp -localhost -rfbport -1 -SecurityTypes None -geometry 1280x800 -depth 24 >"$ev/xserver.log" 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || test $? == 143' EXIT
for ((i=0;i<50;i++)); do if xdpyinfo >/dev/null 2>&1; then break; fi; sleep .1; done
xdpyinfo >/dev/null
set -x
./game --list-display-modes >"$ev/app.list"
./plan inventory >"$ev/reader.list"
cmp "$ev/app.list" "$ev/reader.list"
./plan >"$ev/plan.log"
offer=$(sed -n 's/^selected_offer /--exclusive /p' "$ev/plan.log")
grep -Fx -- "$offer" "$ev/app.list"
rc=0
./game --display 4294967295 --desktop --frames 1 >"$ev/missing.log" || rc=$?
[[ $rc == 1 ]]
grep -Fx 'requested display ID unavailable' "$ev/missing.log"
rc=0
SDL_VIDEO_DRIVER=dummy ./plan >"$ev/no-refresh.log" || rc=$?
[[ $rc == 1 ]]
grep -Fx 'no advertised timing with a known refresh' "$ev/no-refresh.log"
rm -f "$ev/2.times" "$ev/2-5.times"
for affinity in 2 2-5; do
    for run in 1 2 3 4 5; do
        for action in inventory plan; do
            args=()
            if [[ $action == inventory ]]; then args+=(inventory); fi
            /usr/bin/time -ao "$ev/$affinity.times" -f "$run $action %e %U %S %M" taskset -c "$affinity" ./plan "${args[@]}" >trial.stdout
            expect=plan.log
            if [[ $action == inventory ]]; then expect=reader.list; fi
            cmp trial.stdout "$ev/$expect"
        done
    done
done
failed=0
for sanitizer in address thread; do
    test -x "$sanitizer-plan"
        status=0
        ./"$sanitizer-plan" >"$ev/$sanitizer.stdout" 2>"$ev/$sanitizer.stderr" || status=$?
        echo "$status" >"$ev/$sanitizer.exit"
        if ((status)); then cat "$ev/$sanitizer.stderr" >&2; failed=1; else cmp "$ev/$sanitizer.stdout" "$ev/plan.log"; fi
done
exit "$failed"
