#!/usr/bin/env bash
# Terminal, native linker and process boundaries for the Tower disk-unit client.
set -euo pipefail
if (( $# != 3 && $# != 4 )); then
    echo 'Usage: run.sh RETAINED_CLIENT TOWER_RESOURCES RUNTIME_OBJECT [products|direct]' >&2
    exit 2
fi
client=$(realpath -e "$1")
resources=$(realpath -e "$2")
runtime=$(realpath -e "$3")
mode=${4:-products}
case $mode in products|direct) ;; *) echo "Unknown build mode: $mode" >&2; exit 2 ;; esac
linker=$(command -v ld.lld-19 || command -v ld.lld) || { echo 'Install the LLVM native linker (lld).' >&2; exit 1; }
sources=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d)
finish() {
    if [[ -n ${send:-} ]]; then exec {send}>&-; fi
    if [[ -n ${receive:-} ]]; then exec {receive}<&-; fi
    if [[ -n ${pid:-} ]]; then wait "$pid" || true; fi
    rm -rf -- "$scratch"
}
trap finish EXIT
coproc FRONTEND { TOWER_UNIT_TRACE=1 exec "$client" "$mode" "$resources" "$sources/main.tower" "$sources/price.tower" "$scratch"; }
pid=$FRONTEND_PID
send=${FRONTEND[1]}
receive=${FRONTEND[0]}
printf 'Compiler PID %s, mode %s. Edit %s or its imports, then press Enter. EOF closes the session.\n' "$pid" "$mode" "$sources/main.tower"
while IFS= read -r _; do
    printf b >&"$send"
    while true; do
        if ! IFS= read -r line <&"$receive"; then
            echo 'Compiler closed its output before completing the request.' >&2
            wait "$pid" || exit $?
            exit 1
        fi
        case $line in
            unit=*' checks='*|unit=*' formats='*) printf '%s\n' "$line" ;;
            reply=*)
                printf '%s\n' "$line"
                case " $line " in
                    *' ok=1 '*) "$linker" -static -e tower_start "$scratch/entry.o" "$scratch/neighbor.o" "$runtime" -o "$scratch/guest"
                        printf 'New guest stdout:\n'
                        "$scratch/guest" ;;
                    *' ok=0 '*) printf 'Build rejected. No guest was launched.\n' >&2 ;;
                    *) echo 'Unexpected compiler reply.' >&2; exit 1 ;;
                esac
                break ;;
        esac
    done
done
exec {send}>&-
unset send
status=0
wait "$pid" || status=$?
unset pid
exit "$status"
