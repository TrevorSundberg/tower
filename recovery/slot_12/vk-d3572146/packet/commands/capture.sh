#!/usr/bin/env bash
# Capture the child's exit independently from the exit of the expectation check.
set -eu
out=$1; want=$2; shift 2
printf '%q ' "$@" > "$out.cmd"
printf '\n' >> "$out.cmd"
if "$@" >"$out.log" 2>&1; then rc=0; else rc=$?; fi
echo "$rc" > "$out.exit"
if [ "$rc" != "$want" ]; then tail -20 "$out.log"; exit 1; fi
