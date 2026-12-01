#!/usr/bin/env bash
# Includes the fresh stock compiles and guest runs in each process.
set -euo pipefail
for arm in parameter checked; do
    test ! -e "evidence/narrow-$arm.jsonl"
    flock /tmp/tower-host-timing.lock flock /tmp/tower-host2-timing.lock taskset -c 0-3 node \
        --import 'data:text/javascript,const t=performance.now(),c=process.cpuUsage();process.on("exit",()=>console.error(JSON.stringify({wallMs:performance.now()-t,cpuUs:process.cpuUsage(c),peakKiB:process.resourceUsage().maxRSS})))' \
        evidence/replay/local-minimal.mjs "$arm" >"evidence/narrow-$arm.jsonl" 2>"evidence/narrow-$arm.time"
done
