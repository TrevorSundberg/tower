#!/usr/bin/env bash
# Differential check of the generic temporal profile (tower.temporal.opcodes.v2).
# usage: run.sh TOWER WORK_DIR [x86_64-pc-linux-gnu|wasm32-unknown-unknown] [--check-time|--check-peak|--check-process]
#        run.sh TOWER WORK_DIR --linked GUEST.bc [--check-peak] IMAGE IMAGE...
#        run.sh TOWER WORK_DIR --parser|--compiler GUEST.bc [--check-peak|--check-process] [--cost-clock] [CORPUS...]
# Every fixture is compiled twice: as the instrumented guest and as the plain
# module the check uses as an independent oracle.
set -euo pipefail
tc=$(realpath -e "${1:?tower}")
work=$(realpath -m "${2:?output directory}")
target=${3:-x86_64-pc-linux-gnu}
timing=()
process=false
linked=
parser=
if [[ $target = --linked || $target = --parser || $target = --compiler ]]; then
    if [[ $target != --linked ]]; then parser=$target; fi
    linked=$(realpath -e "$4")
    target=x86_64-pc-linux-gnu
    shift 4
    timing=(--check-time)
    if [[ ${1:-} = --check-peak ]]; then timing=(--check-peak); shift; fi
    if [[ -n $parser ]]; then
        if [[ ${1:-} = --check-process ]]; then
            [[ ${timing[0]} = --check-time ]] || { echo "Choose one measurement mode" >&2; exit 2; }
            process=true
            timing=(--process-pair)
            shift
            [[ ${1:-} != --cost-clock ]] || { echo "Measure process peaks separately from phase timings" >&2; exit 2; }
        fi
        if [[ ${1:-} = --cost-clock ]]; then timing+=(--cost-clock); shift; fi
        if (( $# == 0 )); then set -- resize mixed; fi
        for corpus in "$@"; do
            case "$corpus" in
                diagnostics|operand-call|resize-operand-call|undo-operand-call|undo-alias-producer|held-out-decimal|limit-functions|growth|regrow)
                    [[ $parser = --compiler ]] || { echo "$corpus requires --compiler" >&2; exit 2; } ;;
                resize|mixed|alias-producer|number-small|operand-body|messages|\
                resize-alias-producer|resize-number-small|resize-operand-body|resize-messages|resize-loop) ;;
                *) echo "Unknown compiler corpus $corpus" >&2; exit 2;;
            esac
        done
    else
        (( $# >= 2 )) || { echo "Expected at least two images" >&2; exit 2; }
    fi
elif (( $# > 3 )); then
    [[ $# = 4 && ( $4 = --check-time || $4 = --check-peak || $4 = --check-process ) ]] ||
        { echo "Expected --check-time, --check-peak or --check-process" >&2; exit 2; }
    if [[ $4 = --check-process ]]; then process=true; else timing=("$4"); fi
fi
sdk=${TOWER_SYSROOT:-/}
root=$(cd "$(dirname "$0")/../../.." && pwd -P)
cd "$root"
source scaffolding/tests/native_opcodes/fixture_jobs.sh
f=scaffolding/tests/native_generic
mkdir -p "$work"
case "$target" in
    x86_64-pc-linux-gnu) suffix=host-linux-x64;;
    wasm32-unknown-unknown) suffix=wasm32;;
    *) echo "Unsupported check target $target" >&2; exit 2;;
esac
flags=(--target "$target" --emit object --jobs 1 --foundation scaffolding/foundation.tower)
numeric=(--numeric-semantics deterministic)
# The guest runtime is the compiler's own resource, built from the same tree.
# TOWER_GENERIC_RUNTIME selects another one explicitly, never implicitly.
runtime=${TOWER_GENERIC_RUNTIME:-$(dirname "$tc")/share/tower/runtime-$suffix.ll}
[[ -f $runtime ]] || { echo "No guest runtime at $runtime: build tower's share/tower resources or set TOWER_GENERIC_RUNTIME" >&2; exit 2; }
printf 'tower.temporal.opcodes.v2\n' > "$work/profile"
# Both hosts supply their own main, so neither calls tower_main. Library
# mode emits static initializers and rejects ones that need startup code.
if [[ ${timing[0]:-} = --check-peak ]]; then
    # Redirect just the checker object. The probe itself, the ordinary
    # oracle and platform workers continue to use the real allocator.
    "$tc" "$f/check.tower" --library "${flags[@]}" --optimized-ir "$work/check.ll" -o "$work/unmetered.o"
    "$tc" "$f/peak.tower" "${flags[@]}" --library --optimized-ir "$work/peak.ll" -o "$work/peak.o"
    sed -E 's/@tower_((re|de)?allocate)\(/@measured_\1(/g' "$work/check.ll" |
        llvm-link - "$work/peak.ll" -o - | llc -filetype=obj -relocation-model=pic -o "$work/check.o"
else
    "$tc" "$f/check.tower" --library "${flags[@]}" -o "$work/check.o"
fi
# Every check reports process memory through the process_* hooks. The
# process mode links the platform probe; every other mode links no-ops.
probe_source=$f/process_probe_none.tower
if [[ $process = true ]]; then
    case "$suffix" in
        host-linux-x64) probe_source=$f/process_probe_linux.tower;;
        windows-x64) probe_source=$f/process_probe_windows.tower;;
        *) echo "--check-process has no process probe for $target" >&2; exit 2;;
    esac
fi
"$tc" "$probe_source" "${flags[@]}" --library -o "$work/process-probe.o"

# In process mode every check starts in a separate reference process. The reference performs all of its
# comparisons as usual. A compiler pair also runs them in the owner after
# every measurement, using the same pinned inputs. For standalone fixtures
# the owner (check.tower --process-owner) repeats only
# the session operations under the probe, without fresh recordings, and must
# reproduce every reference receipt: K:N:occurrences:executed:retained:fresh.
owner_receipts() {
    sed -nE \
        -e 's/^revision=([1-9][0-9]*) .* occurrences=([0-9]+) .* executed=([0-9]+) over_time=[01] retained_bytes=([0-9]+) fresh_bytes=([0-9]+) .*/p:\1:\2:\3:\4:\5/p' \
        -e 's/^discard_revision=([0-9]+) .* retained_bytes=([0-9]+) fresh_bytes=([0-9]+) high_work=[01] executed=([0-9]+) occurrences=([0-9]+) .*/d:\1:\5:\4:\2:\3/p' \
        -e 's/^restore_revision=([0-9]+) retained_bytes=([0-9]+) fresh_bytes=([0-9]+) high_work=[01] executed=([0-9]+) occurrences=([0-9]+) .*/r:\1:\5:\4:\2:\3/p' |
        paste -sd, -
}
# usage: process_pair RUNNER_LENGTH RUNNER... ARGUMENTS...
# The reference trace goes to stdout; owner reports go beside the runner's
# last word. An owner may lack an exact counter for later windows (a Windows
# owner nests one job per window). Each pass then replays the whole sequence
# and measures from the first action the previous pass could not.
process_pair() {
    local length=$1
    shift
    local command=("${@:1:length}") arguments=("${@:length+1}")
    local reference status=0 receipts report count from=0 next option=--process-owner rc
    local -a ending
    local counts='fit=[0-9]+ excess=[0-9]+ unresolved=[0-9]+'
    local totals="^process_totals actions=[0-9]+ strict_$counts untrimmed_$counts trimmed=[0-9]+$"
    reference=$(mktemp "$work/reference.XXXXXX")
    "${command[@]}" "${arguments[@]}" > "$reference" || status=$?
    cat "$reference"
    # A linked timing failure is reported after the last batch. Require
    # both the exit code and its exact count before selecting any windows.
    local late_reference=0 late='^(revision=[1-9][0-9]*|discard_revision=[0-9]+|restore_revision=[0-9]+) .* over_time=1( |$)' misses
    if (( status == 3 )) && [[ ${arguments[0]:-} = --process-pair ]]; then
        misses=$(grep -Ec "$late" "$reference") || return "$status"
        [[ $(tail -n 1 "$reference") == "process_time_misses=$misses" ]] || return "$status"
        late_reference=1
    fi
    if (( status == 0 || late_reference )); then
        receipts=$(owner_receipts < "$reference")
        # Every reference here edits the input. Losing all actions would
        # skip the owner, and a partial parse would measure the wrong set.
        local actions
        actions=$(sed -nE '/^(revision=[1-9]|discard_revision=|restore_revision=)/p' "$reference" | wc -l)
        count=$(tr ',' '\n' <<< "$receipts" | wc -l)
        if [[ -z $receipts ]] || (( count != actions )); then
            echo "${command[-1]}: incomplete process receipts for $actions actions (see $reference)" >&2
            return 1
        fi
        if [[ ${arguments[0]:-} = --process-pair ]]; then
            # Compiler pins have process-local addresses. Select by work.
            # The owner measures its byte charges against the same pins.
            option=--process-select
            receipts=$(tr ',' '\n' <<< "$receipts" | cut -d: -f1-4 | paste -sd, -)
        fi
        while true; do
            report=$(mktemp "${command[-1]}.owner.XXXXXX")
            mv "$report" "$report.process"
            report=$report.process
            rc=0
            "${command[@]}" "$option" "$receipts" --process-from "$from" "${arguments[@]}" > "$report" || rc=$?
            # A completed owner can both fail an exact peak and run out of
            # exact windows. Keep its failure while measuring the remainder.
            if (( rc == 3 )) && [[ $option = --process-select ]]; then
                status=$rc
                misses=$(grep -Ec "$late" "$report") || return "$status"
                mapfile -t ending < <(tail -n 3 "$report")
                [[ ${ending[0]:-} == "process_time_misses=$misses" ]] || return "$status"
                ending=("${ending[@]:1}")
            elif (( rc != 0 )); then
                (( status != 0 )) || status=$rc
                echo "${command[-1]}: process measurement failed (see $report)" >&2
                mapfile -t ending < <(tail -n 3 "$report")
                [[ ${ending[2]:-} == "process_probe_error A repair process peak exceeded the bound or remains unresolved" ]] || break
            else
                mapfile -t ending < <(tail -n 2 "$report")
            fi
            if [[ ${ending[0]:-} != "owner actions=$count receipts_matched=$count receipts=$count owner matched" ||
                  ! ${ending[1]:-} =~ $totals ]]; then
                echo "${command[-1]}: the process owner did not complete all $count receipts (see $report)" >&2
                (( status != 0 )) || status=1
                break
            fi
            next=$(sed -nE '/^process_[a-z]+=[0-9]+ action=[0-9]+ .* window_exact=0 /{s/^process_[a-z]+=[0-9]+ action=([0-9]+) .*/\1/p;q}' "$report")
            [[ -n $next ]] || break
            if (( next <= from )); then
                echo "${command[-1]}: a process pass made no progress at action $next (see $report)" >&2
                (( status != 0 )) || status=1
                break
            fi
            from=$next
        done
    fi
    rm -f "$reference"
    return $status
}

# The oracle's mutable globals share one section between two markers, the
# first and last globals of the module, so the check can restore them.
oracle_bounds="$work/oracle-bounds.ll"
cat > "$oracle_bounds" <<'EOF'
@tower.oracle.end = internal global i8 0, section "tower_oracle", align 1
define ptr @fresh_globals_start() { ret ptr @tower.oracle.begin }
define ptr @fresh_globals_end() { ret ptr getelementptr (i8, ptr @tower.oracle.end, i64 1) }
EOF

build_generic_oracle() {
    local base=$1
    # Rebind the oracle imports before compiling its private definitions.
    # The check runs the oracle many times in one process, so its mutable
    # globals share one section the check restores before every run.
    { sed -E -e 's/@tower_main\(/@fresh_root(/g' -e 's/@platform_read\(/@fresh_read(/g' \
        -e 's/@platform_write\(/@fresh_write(/g' -e 's/@tower_print\(/@fresh_print(/g' \
        -e '/^@llvm\./! s/^(@[^ ]+ = (internal|private)( unnamed_addr)? global .*), align ([0-9]+)$/\1, section "tower_oracle", align \4/' \
        -e '/^target triple/a @tower.oracle.begin = internal global i8 0, section "tower_oracle", align 1' \
        "$base.plain.ll"; cat "$oracle_bounds"; } |
        opt -passes='internalize,globaldce' -internalize-public-api-list=fresh_root,fresh_globals_start,fresh_globals_end |
        llc -filetype=obj -relocation-model=pic -o "$base.fresh.o"
}

# A linked compiler guest already contains the implementation of its imports.
# Give both the instrumenter and the plain oracle the same optimized module.
if [[ -n $linked ]]; then
    n=$(dirname "$tc")
    libs=(-L"$n" -Wl,-rpath,"$n" -ltower-execution-services -lLLVM-19 -ldl)
    "$tc" "$f/linked.tower" "${flags[@]}" --library -o "$work/linked.o"
    clang -fuse-ld=lld "$work/linked.o" "${libs[@]}" -o "$work/linked"
    "$work/linked" "$linked" "$work/guest.bc"
    opt -passes=verify -disable-output "$work/guest.bc"
    llc -O0 -filetype=obj -relocation-model=pic "$work/guest.bc" -o "$work/guest.o"
    llvm-dis "$linked" -o "$work/guest.plain.ll"
    build_generic_oracle "$work/guest"
    if [[ -n $parser ]]; then
        "$tc" scaffolding/tests/temporal_slice/parse_host.tower --library "${flags[@]}" -o "$work/parse_host.o"
        # The compiler library owns the pinned grammar. Keep its buffer
        # allocator and frees paired even when the checker is metered.
        llvm-objcopy --wildcard --localize-symbol='bytes_*' --redefine-sym=main=checker_main \
            "$work/check.o" "$work/common.o"
        clang -fuse-ld=lld -Wl,--wrap=tower_generic_run_v1 "$work/common.o" "$work/parse_host.o" \
            "$work/guest.o" "$work/guest.fresh.o" "$work/process-probe.o" "${libs[@]}" -o "$work/check"
        for corpus in "$@"; do
            if [[ $process = true ]]; then
                process_pair 1 "$work/check" "${timing[@]}" "$corpus" "$parser" | tee "$work/$corpus.trace"
            else
                "$work/check" "${timing[@]}" "$corpus" "$parser" | tee "$work/$corpus.trace"
            fi
        done
    else
        clang -fuse-ld=lld "$work/check.o" "$work/guest.o" "$work/guest.fresh.o" "$work/process-probe.o" "${libs[@]}" -o "$work/check"
        "$work/check" "${timing[@]}" revisions "$@" | tee "$work/guest.trace"
    fi
    exit 0
fi

exports=tower_allocate,tower_reallocate,tower_deallocate,platform_write,tower_trap
exports+=,tower_strict_float_binary,tower_strict_float_convert,tower_strict_float_from_integer,tower_strict_float_to_integer
if [[ $suffix = wasm32 ]]; then exports+=,malloc,realloc,free; fi
opt -passes='internalize,globaldce,default<O2>' "-internalize-public-api-list=$exports" "$runtime" -o "$work/runtime.bc"
llc -filetype=obj -relocation-model=pic "$work/runtime.bc" -o "$work/runtime.o"
if [[ $suffix = wasm32 ]]; then
    archive=$(realpath -e "${WASI_LIBC:?set WASI_LIBC to the target libc.a}")
    wasi_clang=$(dirname "$archive")/../../../../bin/clang
    builtins=$("$wasi_clang" --target=wasm32-wasip1 --print-libgcc-file-name)
    mkdir -p "$work/libc"
    members=(atoi.c.obj memcmp.c.obj strcmp.c.obj strlen.c.obj memcpy.c.obj memmove.c.obj memset.c.obj)
    (cd "$work/libc" && llvm-ar x "$archive" "${members[@]}")
    # Single-fiber signal checks use the platform's nonblocking operations.
    # Drop the browser worker and timed-wait imports from the plain oracle.
    "$tc" scaffolding/host/work_wasi.tower --library "${flags[@]}" --optimized-ir "$work/work-wasi.ll" -o "$work/work-wasi.o"
    opt -passes='internalize,globaldce' -internalize-public-api-list=work_signal_open,work_signal_close,work_signal_post,work_signal_try "$work/work-wasi.ll" |
        llc -filetype=obj -relocation-model=pic -o "$work/signals.o"
    mkdir -p "$work/signals"
    (cd "$work/signals" && llvm-ar x "$archive" sem_init.c.obj sem_destroy.c.obj sem_post.c.obj sem_trywait.c.obj \
        __errno_location.c.obj errno.c.obj __wait.c.obj futex.c.obj)
fi
# The oracle of a threaded fixture runs real platform threads. The guest
# itself never does: the host schedules its threads as fibers.
if [[ $suffix = host-linux-x64 ]]; then
    "$tc" scaffolding/host/work_linux.tower --library "${flags[@]}" -o "$work/platform-worker.o"
    "$tc" scaffolding/host/memory.tower --library "${flags[@]}" -o "$work/platform-memory.o"
fi

# Finish the shared objects and the negative check before starting any
# background compilers so all work fits in the same job grant.
"$tc" "$f/foreign_callee.tower" --library "${flags[@]}" "${numeric[@]}" -o "$work/foreign-callee.o"
if "$tc" "$f/foreign_refused.tower" "${flags[@]}" --execution-profile "$work/profile" -o "$work/foreign-refused.o" 2> "$work/foreign-refused.err"; then
    echo "foreign_refused: compiled without a contract" >&2; exit 1
fi
grep -q "cannot track foreign call foreign_peek: it receives guest memory" "$work/foreign-refused.err" || { cat "$work/foreign-refused.err" >&2; exit 1; }
echo "foreign_refused: rejected at compile time"

# Extra objects linked into each check, such as a foreign callee.
links=()
# The check mode: "recorded" compares with fresh recordings only (see check.tower).
mode=revisions
shared_fixtures=false
run_case() {
    local name=$1 source=$2 option=$3
    shift 3
    local base="$work/$name"
    local extra=() link_args=()
    [[ -n $option ]] && extra=("$option")
    for l in "${links[@]}"; do link_args+=(--link "$l"); done
    "$tc" "$source" "${flags[@]}" "${numeric[@]}" --optimized-ir "$base.plain.ll" "${extra[@]}" -o "$base.plain.o"
    # Only the shared inventory includes Linux-only oracles on Wasm.
    # Every explicitly requested case below must produce a receipt.
    if [[ $suffix = wasm32 && $shared_fixtures = true ]] && grep -Eq '^declare .*@work_(thread_|gate_|signal_wait)' "$base.plain.ll"; then
        echo "$name: native threaded oracle only"
        return
    fi
    if [[ $suffix = wasm32 ]] && grep -Eq '^declare .*@work_signal_' "$base.plain.ll"; then
        links+=("$work/signals.o" "$work"/signals/*.c.obj)
    fi
    if [[ $suffix = host-linux-x64 && $name = callee ]]; then extra+=(--optimized-ir "$base.generic.ll"); fi
    "$tc" "$source" "${flags[@]}" "${numeric[@]}" --execution-profile "$work/profile" "${extra[@]}" -o "$base.o"
    build_generic_oracle "$base"
    if [[ $suffix = host-linux-x64 ]]; then
        local support=(--link "$base.fresh.o" --link "$work/runtime.o" --link "$work/platform-worker.o" --link "$work/platform-memory.o")
        "$tc" --sysroot "$sdk" --link-executable "$work/check.o" --link "$base.o" --link "$work/process-probe.o" "${support[@]}" "${link_args[@]}" -o "$base"
        if [[ $name = callee ]]; then
            # With optimized IR, fast instruction selection used to discard
            # the resume call to rotate because it still claimed memory(none).
            llc -O0 -filetype=obj -relocation-model=pic "$base.generic.ll" -o "$base.resume.o"
            "$tc" --sysroot "$sdk" --link-executable "$work/check.o" --link "$base.resume.o" --link "$work/process-probe.o" "${support[@]}" -o "$base.resume"
            local resume_prefix=()
            if [[ $process = true ]]; then resume_prefix=(process_pair 1); fi
            "${resume_prefix[@]}" "$base.resume" "${timing[@]}" balanced rhello rHello rhello > "$base.resume.trace"
            echo "callee-resume: $(tail -n 1 "$base.resume.trace")"
        fi
        local runner=("$base")
    else
        wasm-ld --no-entry --stack-first -z stack-size=1048576 --initial-memory=67108864 --max-memory=1073741824 --export=main --export=malloc --export=flush_check_report --allow-undefined \
            "$work/check.o" "$base.o" "$base.fresh.o" "$work/process-probe.o" "$work/runtime.o" "${links[@]}" "$work"/libc/*.obj "$builtins" -o "$base.wasm"
        local runner=(node scaffolding/tests/native_opcodes/wasm_host.mjs "$base.wasm")
    fi
    runner+=("${timing[@]}")
    if [[ $process = true ]]; then runner=(process_pair "${#runner[@]}" "${runner[@]}"); fi
    if [[ $name = bulk_expression || $name = parity ]]; then
        local edits=79 receipt
        if [[ $name = parity ]]; then edits=16; fi
        "${runner[@]}" "$name" > "$base.diagnostics.trace"
        receipt=$(tail -n 1 "$base.diagnostics.trace")
        # One valid preview is also superseded by the invalid replacement.
        [[ $receipt == "generic revisions=$edits "* && $receipt == *" discarded=$((edits+1)) "* && $receipt == *' passed' ]] ||
            { echo "$name: incomplete diagnostic edit sequence" >&2; return 1; }
        echo "$name-diagnostics: $receipt"
    elif [[ $name = command_join ]]; then
        "${runner[@]}" duplicate_trap > "$base.duplicate.trace"
        local duplicate
        duplicate=$(tail -n 1 "$base.duplicate.trace")
        [[ $duplicate == 'generic revisions=3 dispatched=0 '*' discarded=2 '*' passed' ]] || { echo "$name: duplicate ran past a trap" >&2; return 1; }
        echo "duplicate trap: $duplicate"
    elif [[ $name = rot13 ]]; then
        "${runner[@]}" repeated > "$base.repeated.trace"
        local -a repeated
        mapfile -t repeated < <(grep '^generic revisions=' "$base.repeated.trace")
        (( ${#repeated[@]} == 4 )) || { echo "$name: missing repeated splice receipts" >&2; return 1; }
        local result
        for result in "${repeated[@]}"; do
            [[ $result == 'generic revisions=3 '*' passed' ]] || { echo "$name: bad repeated splice receipt" >&2; return 1; }
            echo "repeated: $result"
        done
        "${runner[@]}" prefixes 128 > "$base.prefixes.trace"
        result=$(tail -n 1 "$base.prefixes.trace")
        [[ $result == 'generic revisions=117 '*' passed' ]] || { echo "$name: missing prefix edits" >&2; return 1; }
        grep -qx 'proposals=128 accepted=117 cancelled=11' "$base.prefixes.trace"
        echo "prefixes: $result"
        "${runner[@]}" boundaries > "$base.boundaries.trace"
        result=$(tail -n 1 "$base.boundaries.trace")
        [[ $result == 'generic revisions=80 '*' discarded=52 '*' passed' ]] || { echo "$name: missing boundary edits" >&2; return 1; }
        echo "boundaries: $result"
    elif [[ $name = rot13_unoptimized || $name = failed_read ]]; then
        # In rot13 only the last two letters take the uppercase arm.
        # Failed streams must leave the shifted stdin loop eligible too.
        local width lower result probes short
        for width in 320 1280; do
            printf -v lower '%*s' "$width" ''
            lower=${lower// /a}AB
            "${runner[@]}" sparse_reads "$lower" "X$lower" "$lower" > "$base.sparse.$width.trace"
            result=$(tail -n 1 "$base.sparse.$width.trace")
            [[ $result == 'generic revisions=2 '*' passed' ]] || { echo "$name: missing sparse branch receipt" >&2; return 1; }
            # A missing pair of reports must fail even when both files agree.
            probes=$(grep '^read_probes=' "$base.sparse.$width.trace") &&
                [[ $probes =~ ^read_probes=[1-9][0-9]*$'\n'read_probes=[1-9][0-9]*$ ]] ||
                { echo "$name: expected two probe counts for width $width" >&2; return 1; }
            if [[ $width == 320 ]]; then
                short=$probes
            elif [[ $probes != "$short" ]]; then
                echo "$name: probe counts changed from $short to $probes with a longer suffix" >&2
                return 1
            fi
            echo "$name-sparse-$width: $result"
        done
    elif [[ $name = schedule_relabel ]]; then
        # Change loop sites with and without an earlier retirement.
        local image result
        for image in 11 12; do
            "${runner[@]}" revisions 90 "$image" 90 "$image" > "$base.$image.trace"
            result=$(tail -n 1 "$base.$image.trace")
            [[ $result = 'generic revisions=3 '*' discarded=2 '*' passed' ]] ||
                { echo "$name: incomplete $image contraction" >&2; return 1; }
            if [[ ${timing[0]:-} = --check-peak ]]; then
                grep -q '^peak_revision=1 high_work=1 ' "$base.$image.trace" ||
                    { echo "$name: $image shrink missed the high-work peak check" >&2; return 1; }
            fi
            echo "$name-$image: $result"
        done
    elif [[ $name = schedule_permits ]]; then
        # Start at the largest one-byte count in a separate session. The
        # extra event pages used to exceed the peak bound only at this size.
        # Returning to the first image keeps both discarded previews at
        # edit 12 unchanged and stresses access-slot reclamation at 13.
        # Open a second signal while dropping to two permits. This makes
        # the short replacement re-execute at least 90% of its operations.
        "${runner[@]}" revisions hex:58ff hex:59ff hex:58ff hex:58fe hex:59fe hex:5901 hex:5801 hex:5800 '' \
            hex:58ff hex:59ff2b hex:58ff2b hex:59ff2b hex:58ff hex:58022b > "$base.max.trace"
        local result
        result=$(tail -n 1 "$base.max.trace")
        [[ $result == 'generic revisions=14 '*' passed' ]] || { echo "$name: missing maximum count receipt" >&2; return 1; }
        if [[ ${timing[0]:-} = --check-peak ]]; then
            grep -q '^peak_revision=14 high_work=1 ' "$base.max.trace" ||
                { echo "$name: the two-permit shrink missed the high-work peak check" >&2; return 1; }
        fi
        echo "$name-max: $result"
    elif [[ $name = multiple_signals || $name = loop_count || $name = guards ]]; then
        # Stop on a sync, inside a region, before output, at the final
        # row and after completion. Reverse and discard at each boundary.
        local limit receipt test_mode decision_limit=0 operation_limit=0 guard_limit=0 limits=(23 41 100 108 109) longer=hex:0102 shorter=hex:0002
        if [[ $name = loop_count ]]; then
            # Interrupt the loop decision, arithmetic and an effect.
            # The two targets lower a different number of arithmetic operations.
            decision_limit=145
            operation_limit=165
            if [[ $suffix = wasm32 ]]; then decision_limit=151; operation_limit=145; fi
            limits=("$decision_limit" "$operation_limit" 175)
            longer=5abcdef
            shorter=3abcdef
        elif [[ $name = guards ]]; then
            # Stop immediately before the division trap, then allow that row.
            guard_limit=32
            if [[ $suffix = wasm32 ]]; then guard_limit=38; fi
            limits=("$((guard_limit-1))" "$guard_limit")
            longer=d93
            shorter=d90
        fi
        for limit in "${limits[@]}"; do
            test_mode=limit
            if [[ $limit = "$decision_limit" ]]; then test_mode=decision_limit; fi
            if [[ $limit = "$operation_limit" ]]; then test_mode=operation_limit; fi
            if [[ $limit = "$guard_limit" ]]; then test_mode=guard_limit; fi
            "${runner[@]}" "$test_mode" "$limit" "$longer" "$shorter" "$longer" "$shorter" > "$base.$limit.trace"
            receipt=$(tail -n 1 "$base.$limit.trace")
            [[ $receipt = 'generic revisions=3 '*' passed' ]] || { echo "$name: missing limit $limit receipt" >&2; return 1; }
            echo "$name-limit-$limit: $receipt"
        done
    elif [[ $name = struct_return ]]; then
        # Stop before the second packet read. Inserting a byte at the
        # front shifts the first packet and reaches the unexecuted read.
        local receipt
        "${runner[@]}" limit 28 "$1" "R$1" "$1" "R$1" > "$base.limit.trace"
        receipt=$(tail -n 1 "$base.limit.trace")
        [[ $receipt = 'generic revisions=3 '*' passed' ]] || { echo "$name: missing read limit receipt" >&2; return 1; }
        echo "$name-limit: $receipt"
    elif [[ $name = group_params ]]; then
        "${runner[@]}" result_limit 220 54aq 14aq 54aq 14aq > "$base.result.trace"
        local result
        result=$(tail -n 1 "$base.result.trace")
        [[ $result == "generic revisions=3 "*' passed' ]] || { echo "$name: missing call result receipt" >&2; return 1; }
        echo "$name-result: $result"
    elif [[ $name = mixed_reads ]]; then
        local body receipt
        "${runner[@]}" mixed_display > "$base.display.trace"
        receipt=$(tail -n 1 "$base.display.trace")
        [[ $receipt == 'generic revisions=12 '*' discarded=8 '*' differential passed' ]] || { echo "$name: missing display receipt" >&2; return 1; }
        echo "$name-display: $receipt"
        "${runner[@]}" keep_last T0abcdef T0Xabcdef T0abcdef T0Xabcdef T0abcdef > "$base.failed-tail.trace"
        receipt=$(tail -n 1 "$base.failed-tail.trace")
        [[ $receipt == 'generic revisions=4 '*' discarded=2 '*' differential passed' ]] || { echo "$name: missing failed tail receipt" >&2; return 1; }
        echo "$name-failed-tail: $receipt"
        # Refuse every allocation of a splice, also while its rows wait.
        if [[ ${timing[0]:-} = --check-peak ]]; then
            "${runner[@]}" refused_splice > "$base.refused.txt"
            [[ $(grep -c '^refused_splice=' "$base.refused.txt") = 3 ]] || { echo "$name: missing refused splices" >&2; return 1; }
        fi
        # Neither the header width nor a single field predicts the next
        # matching visit. Keep the work bound as the tail grows 16-fold.
        local tail=abcdefghijklmnopqrstuvwxyz0123456789ABCD
        local records=C123C456C789CabcCdefCghiCjklCmnoCpqrCstu
        local same=@DHLPTdhlt scale old edited mixed header
        same="$same$same$same$same"
        # A displaced read can also have an independently changed request.
        # X is inside a record until the insertion makes it a record start.
        "${runner[@]}" revisions "D23A456$same" "DDC123A456$same" "D23A456$same" \
            "DDC123A456$same" "DDC123@@X@$same" "DDC123A456@@X@$same" "DDC123@@X@$same" > "$base.rebind.trace"
        receipt=$(tail -n 1 "$base.rebind.trace")
        [[ $receipt == 'generic revisions=6 '*' discarded=4 '*' differential passed' ]] || { echo "$name: missing rebind receipt" >&2; return 1; }
        echo "$name-rebind: $receipt"
        # One inserted byte switches the entire loop. Exercise the read
        # index at 640 bytes and both sides of the output table's growth.
        # At 8,192 bytes a late output resize overlapped both displays
        # and exceeded the accepted plus fresh history budget on Linux.
        local width selector
        for width in 640 4090 4096 8192; do
            printf -v body '%*s' "$width" ''
            old="DDC123${body// /@}"
            edited="z$old"
            selector=revisions
            if [[ $width = 640 ]]; then selector=divergent_reads; fi
            local divergent="$base.divergent.$width.trace"
            "${runner[@]}" "$selector" "$old" "$edited" "$old" "$edited" "$old" > "$divergent"
            receipt=$(tail -n 1 "$divergent")
            [[ $receipt == 'generic revisions=4 '*' discarded=2 '*' differential passed' ]] || { echo "$name: missing divergent loop receipt" >&2; return 1; }
            echo "$name-divergent-$width: $receipt"
        done
        for scale in 1 16; do
            if [[ $scale = 16 ]]; then
                same="$same$same$same$same"
                same="$same$same$same$same"
                tail="$tail$tail$tail$tail"
                tail="$tail$tail$tail$tail"
                records="$records$records$records$records"
                records="$records$records$records$records"
            fi
            # Expose a signal, undo, then remove the hidden X. The next
            # insertion and deletion must cost the same as on a fresh parent.
            old="DDC123@@@@$same$same"
            edited="DDC123A456@@@@$same$same"
            local clean="$base.clean.$scale.trace" removed="$base.removed.$scale.trace"
            "${runner[@]}" revisions "$old" "$edited" "$old" > "$clean"
            "${runner[@]}" revisions "DDC123@@X@$same$same" "DDC123A456@@X@$same$same" \
                "DDC123@@X@$same$same" "$old" "$edited" "$old" > "$removed"
            grep -q '^generic revisions=2 .* differential passed$' "$clean"
            grep -q '^generic revisions=5 .* discarded=2 .* differential passed$' "$removed"
            sed -nE 's/^revision=[12] .* (dispatched=.* executed=[0-9]+) .*/\1/p' "$clean" > "$clean.work"
            sed -nE 's/^revision=[45] .* (dispatched=.* executed=[0-9]+) .*/\1/p' "$removed" > "$removed.work"
            [[ $(wc -l < "$clean.work") = 2 ]] || { echo "$name: missing clean splice work" >&2; return 1; }
            cmp "$clean.work" "$removed.work"
            for old in "ab$tail" "PP$tail" "DDC012C..AC.G.$records"; do
                edited="X$old"
                if [[ $old = PP* ]]; then edited="PP12345$tail"; fi
                # After the header the next starts are 4, 8, 11 and 13.
                # Only the last one maps to an old start beyond the edit.
                if [[ $old = DD* ]]; then edited="DDC012BC..AC.G.$records"; fi
                local trace="$base.${old:0:2}.$scale.trace"
                "${runner[@]}" mixed_reads "$old" "$edited" "$old" "$edited" "$old" > "$trace"
                mixed=$(tail -n 1 "$trace")
                [[ $mixed == 'generic revisions=4 '*' passed' ]] || { echo "$name: missing receipt in $trace" >&2; return 1; }
                echo "$name-${old:0:2}-$scale: $mixed"
            done
            # Change width at the mapped cursor (DD) or one read later
            # (DL). Two one-byte reads realign the cursor in either case.
            for header in DD DL; do
                old="${header}C123$same$same"
                edited="${header}C123A456$same$same"
                trace="$base.width.$header.$scale.trace"
                "${runner[@]}" mixed_reads "$old" "$edited" "$old" "$edited" "$old" > "$trace"
                mixed=$(tail -n 1 "$trace")
                [[ $mixed == 'generic revisions=4 '*' discarded=2 '*' differential passed' ]] || { echo "$name: missing receipt in $trace" >&2; return 1; }
                echo "$name-width-$header-$scale: $mixed"
            done
        done
    elif [[ $name = splice || $name = recursion_unoptimized ]]; then
        local old edited mixed more_edits=() revisions=3
        if [[ $name = splice ]]; then
            "${runner[@]}" splice_limit abcdefgh aAbcdefgh abcdefgh aAbcdefgh > "$base.limit.trace"
            mixed=$(tail -n 1 "$base.limit.trace")
            [[ $mixed == 'generic revisions=3 '*' passed' ]] || { echo "$name: missing splice limit receipt" >&2; return 1; }
            echo "$name-limit: $mixed"
            # The writer inserts at zero. The final group stops on '!'
            # with four unread bytes. In the longer case even the bytes
            # at the old delimiter position stay equal after insertion.
            local width prefix ending
            for width in 80 512; do
                printf -v prefix '%*s' "$width" ''
                ending='Z!ENDtail'
                if [[ $width = 512 ]]; then ending='Zabc!!!!!tail'; fi
                old="${prefix// /a}$ending"
                edited="a$old"
                "${runner[@]}" stopped_prefix "$old" "$edited" "$edited" "$old" > "$base.stopped.$width.trace"
                mixed=$(tail -n 1 "$base.stopped.$width.trace")
                [[ $mixed == 'generic revisions=3 '*' passed' ]] || { echo "$name: missing stopped prefix receipt" >&2; return 1; }
                echo "$name-stopped-$width: $mixed"
            done
            # An early delimiter moves the four-byte reads out of phase.
            old=abcdeZ0123456789abcdef0123456789abcdef
            edited="Z$old"
            # The new first group stops reading before the previous EOF.
            more_edits=("$old" 'abcdeZ!XYZ0123456789abcdef0123456789abcdef' "$old")
            revisions=6
        else
            # The child and its caller check one site at the same cursor.
            old=Recursesabcdefghijklmnop
            edited=RecursesXabcdefghijklmnop
        fi
        "${runner[@]}" keep_last "$old" "$edited" "$old" "$edited" "${more_edits[@]}" > "$base.mixed.trace"
        mixed=$(tail -n 1 "$base.mixed.trace")
        [[ $mixed == "generic revisions=$revisions "*' passed' ]] || { echo "$name: missing mixed-read receipt" >&2; return 1; }
        echo "$name-mixed: $mixed"
    fi
    "${runner[@]}" "$mode" "$@" > "$base.trace"
    local summary
    summary=$(tail -n 1 "$base.trace")
    [[ $summary == 'generic revisions='*' passed' ]] || { echo "$name: missing differential receipt in $base.trace" >&2; return 1; }
    if [[ $name = splice_calls && $process != true ]]; then
        local edit
        for edit in 1 2; do
            grep -Eq "^repair_costs kind=publish edit=$edit memo_hits=[1-9][0-9]* memo_misses=[0-9]+ site_retirements=[1-9]" "$base.trace" ||
                { echo "$name: edit $edit did not retire the old interval by site" >&2; return 1; }
        done
        # The equal-width reverse edit crosses complete calls. The
        # publication relabels the run after cancellation and restore.
        grep -Eq '^repair_costs kind=publish edit=6 memo_hits=0 memo_misses=0 site_retirements=1 row_retirements=0 rows_walked=0 count_walked=0 stamp_walked=0 ' "$base.trace" ||
            { echo "$name: walked a closed decision interval" >&2; return 1; }
    fi
    echo "$name: $summary"
}

t=scaffolding/tests
mode=compiler_enum check_case compiler_enum $t/compiler_source_repair/enum_scan.tower ""
mode=compiler_resize check_case source_resize $t/compiler_source_repair/source_scan.tower ""
mode=compiler_resize check_case import_resize $t/compiler_source_repair/import_scan.tower ""
check_case recursion $t/whole_program_generic_recursion_fixture.tower "" 3a 5a 2a 2b 0b 9z 3a 3a 4a
check_case recursion_unoptimized $t/whole_program_generic_recursion_fixture.tower --no-optimize 3a 5a 2a 0b 9z 3a
mode=balanced check_case callee $t/whole_program_generic_callee_fixture.tower "" uhello rhello whello whallo shallo uhallo u uhello uhello
check_case heap_arm $t/whole_program_generic_heap_arm_fixture.tower "" ab+cdef-g ab-cdef-g ab+cdef+g +abc abc -+x- '' ab+cdef-g
mode=recorded check_case relocated_globals "$f/relocated_globals.tower" "" '' A E D C B E A ''
check_case loop_count $t/whole_program_generic_loop_count_fixture.tower "" 3abcdef 5abcdef 1abcdef 1xbcdef 9abcdef 0abcdef 3abcdef 3abXdef 0ab 0az 2az
# Stop between the two swapping Phis or after the first argument.
# Shorten the prefix, then edit the two producers independently and swap them.
# In 14ba the bias makes both operands equal. Interrupt the swap again,
# resume, then change each producer independently and undo each edit.
group_images=(54aq 14aq 14bq 14br 14ar 54ar 14ar 14aa 14bb 14ab 14ba 54ba 14ba 14ca 14ba 14bb 14ba)
mode=phi_limit check_case group_phi $f/resume_group.tower "" 55 "${group_images[@]}"
mode=param_limit check_case group_params $f/resume_group.tower --no-optimize 146 "${group_images[@]}"
mode=fault_fix check_case fault_fix $t/whole_program_generic_fault_fix_fixture.tower "" 123 193 123 1!3 1!9 113 9 0 '' 123 \
    Rabcdefghijklmnoab Rabcdefghijklmnoa Rabcdefghijklmno RZbcdefghijklmno \
    Rabcdefghijklmnoab Rabcdefghijklmnoac RZbcdefghijklmnoac Rabcdefghijklmnoa \
    MNBdefghijklmnoPxy MNAdefghijklmnoPxy MYAdefghijklmnoPxy \
    MNBdefghijklmnoP MNAdefghijklmnoP MYAdefghijklmnoP MNAdefghijklmnoP MNAdefghijklmnoPx \
    MYAdefghijklmnoPx MNAdefghijklmnoPx MNBdefghijklmnoPx MNWdefghijklmnoPx MNWdefghijklmnoP \
    MNVdefghijklmnoP MNJdefghijklmnoP MNIdefghijklmnoP MNJdefghijklmnoP MNBdefghijklmnoP 123
# A run and its history end at a trap: removing the trap runs on from the
# changed guard decision.
# The 0~ to 1~ edit keeps the trap live and changes only its offset argument.
# Switching AA0~ to AA1~ selects an equal byte. Edit the selected byte and then the displaced one.
mode=trap_tail check_case trap_tail $t/whole_program_generic_trap_tail_fixture.tower "" axb 'a!b' axb 'L!x' Lax 'L!!' 'La!' 'La?' Lab '?ab' '' axb '0~' '1~' '0~' 'AA0~' 'AA1~' 'AB1~' 'CB1~' 'CB0~' 'CD0~' axb \
    @AA0 @AA1 @AB1 @CB1 @CB1x hex:4043423100 @CB1y @CB0y @CD0y @CD0 @CD1 \
    hex:40430031 hex:4043003178 hex:4043003078 @CD0x @CD axb 'a%b' axb
# A trap inside a helper whose caller's block starts with phis.
mode=trap_tail check_case trap_tail_phi $t/whole_program_generic_trap_tail_fixture.tower "" 'L?A' 'LxA' 'L?A' 'L0#X'
mode=trap_text check_case trap_text $t/whole_program_trap_text_fixture.tower "" U '' X Y '' U Z O ''
check_case move $t/whole_program_generic_move_fixture.tower "" 35X 36X 05X 95X 9fX 25 25Y 3 '' 35X
# Foreign calls with ForeignAccess contracts call an ordinary object on host
# copies of their declared ranges; one without a contract is a compile error.
links=("$work/foreign-callee.o")
mode=foreign_text check_case foreign $f/foreign_fixture.tower "" 'ab#cd' 'ab#cD' 'abc#d' 'abcd' '#' '' 'hello#world' 'hello#world#' 'Ab#cd' 'sweep:xy#z' 'ab#cd' \
    @abc hex:40616200 @abc hex:40610063 @abd hex:40006264 hex:40236200 abcd
links=()
# An overlapping move reads a byte it overwrites; a reallocation releases
# the block it reads. Both edits must wake the move and must not wake the
# reallocation itself again.
# Wake a zero-length move, grow it again and then change its source alone.
check_case copy_write_order $t/whole_program_copy_write_order_fixture.tower "" '#A00aaA' '#A0#aaA' $'#AX\naaaa' '#AXAaaaa' '#A00aaA' '@A00aaA' '#A00aaA' '#B00aaA' '#A00aaA'
# Remove the last byte to trap before both copies. Rejoin through the moves,
# then edit and undo each end of both overlapping sources.
check_case heap_move $t/whole_program_heap_move_fixture.tower "" 'AB#X12aZ' 'AAB#X12aZ' 'AB#X12aZ' 'AB#X1Xa!' 'AB#X12aZ' \
    'AB#X12a' 'AB#X12aZ' 'CB#X12aZ' 'AB#X12aZ' 'AB#X13aZ' 'AB#X12aZ' 'AC#X12aZ' 'AB#X12aZ' 'AB#X22aZ' 'AB#X12aZ'
# Shared fixtures of the recorded-shape lane, with the same revisions.
check_case new_path $t/whole_program_new_path_fixture.tower "" ab1 ab9 ab19 ab1 axb1 ab1 'a!b1' ab1 'a?b' ab1 'a?b' 'a?c' abc 99999 '9x!?' x9
check_case nested_return $t/whole_program_nested_return_fixture.tower "" 'ABA#X12aZ' 'AB#X12aZ' 'ABX#X12aZ' 'A#X12aZ' 'AX#X12aZ' 'ABA#X12aZ'
check_case jump_arm $t/whole_program_jump_arm_fixture.tower --no-optimize $' 0#\n#A' $'\nX' 'AX A' 'AB#X12aZ' 'A#!' 'A##!' $' 0#\n#A'
check_case repair_regions $t/whole_program_repair_regions_fixture.tower --no-optimize ABC XBC XDC XDE XDE ABC 'A0 a' '' a
check_case fruit_stand scaffolding/examples/fruit_stand/main.tower "" $'03\n04\n' $'04\n04\n' $'05\n04\n' $'04\n04\n' $'0x\n04\n' $'05\n04\n' $'99\n99\n' $'09\n04\n' $'0?\n0?\n' $'03\n04\n'
check_case stdin_echo $t/whole_program_stdin_echo_fixture.tower "" $'Hello, Tower!\n' $'Jello, Tower!\n' $'Hi\n' '' $'Hello, \xe4\xb8\x96\xe7\x95\x8c \xf0\x9f\x91\x8b\n' $'more than eight bytes here\n' $'Hello, Tower!\n'
# Splices can shift a suffix of reads by whole groups. A change in the
# request or control path can instead require in-place propagation.
check_case splice $t/whole_program_generic_splice_fixture.tower "" abcdefgh xabcdefgh abcxdefgh abcdefghx bcdefgh abcefgh abAcdefgh abAAcdefgh \
    abcdZ1234abcd abcdZ1234xabcd abcdZ1234WXYZabcd abcdZ234abcd '' a sweep:abcAdZ12345 abcdefgh
# New rows of a splice wait outside their site lists until the old ones
# retire. End a rerun in a trap, and undo it past the trapped run's end.
records=abcdefghijklmnopqrstuvwxyz0123456789
check_case splice_trap $f/splice_trap.tower "" "$records$records.!..$records$records" "$records$records+++.!..$records$records" \
    "$records$records.!..$records$records" "$records+$records.!..$records$records" "$records$records+++.!..$records$records" \
    "$records$records+++$records$records" "$records$records.!..$records$records"
# Replace the rows of one activation by those of many calls and back. The
# old interval can then retire by label range while the calls' rows wait.
group=$records$records$records$records$records$records
copied=m$group$group$group$group
check_case splice_calls $f/splice_calls.tower --no-optimize "$copied" "c$copied" "$copied" "cc$copied" "m$copied" "c$copied" "m$copied"
check_case mixed_reads $f/mixed_reads.tower "" ab0123456789 Pab0123456789 PP0123456789 PP012345678 ab0123456789 abcdef Xabcdef abcdef aYbcdef XYaYbcdef aYbcdef '' ab FBxyz FAxyz FBxyz \
    splice:DDC012C..AC.G.C123C456C789CabcCdefCghiCjklCmnoCpqrCstuC123C456C789CabcCdefCghiCjklCmnoCpqrCstu
# A write that fails is not displayed. Removing a trap before it records it
# anew while it fails; a later revision whose write succeeds displays it.
check_case failed_write $t/whole_program_generic_failed_write_fixture.tower "" '!#' 'A#' 'AA' 'A#' '!#' '!A' '' 'sweep:!#'
check_case failed_read $f/failed_read.tower "" '' a ab '' xyz
# A '+' that adds or removes a list node moves every later node while the
# walk frees the same addresses: each release resolves its address again.
# Before the fix the insertions trapped (an access outside a live allocation).
mode=balanced check_case release_moves $t/whole_program_generic_release_moves_fixture.tower "" $'a\nb\nc\nd\ne\nf\n' $'+\nb\nc\nd\ne\nf\n' $'a\nb\nc\nd\ne\nf\n' \
    $'a\nb\n+\nd\ne\nf\n' $'a\nb\nc\nd\ne\nf\n' $'+\nb\n+\nd\n+\nf\n' $'a\n+\nc\nd\ne\nf\n' $'a\nb\nc\nd\ne\nf\n' $'+\nb\n+\nd\n+\nf\n' \
    $'a\nb\nc\nd\ne\nf\n' $'sweep:+\nb\nc\n'
# The strict float-to-integer helper traps inside the runtime, which is no
# generic trap. A guard before each call traps through the trap hook instead:
# a conversion that leaves the destination range ends the run at a trap row,
# in a recording and in a repair (X~# and the multi-byte bytes leave i8).
check_case numeric $t/whole_program_numeric_fixture.tower "" 'XA#' $'X\xc3\xa9#' 'XA#' $'\xc3\xa9B' A $'\xc3\xa9' 'XA#' 'X~#' $'X\xe2\x82\xac#' 'XA#' 'sweep:XA#'
# Every guarded operation reaches its trap only after an edit, then returns
# to range: division and remainder by zero, i8 division overflow, and float
# to integer conversions just past and just inside both ends of u8, i16 and
# i64. Float division to infinity and NaN, and conversion of the widest
# integers, run the other strict helpers in the host on those values.
guard() {
    local p=(643933 723935 6f8002 758040 738080 778080 663631 673631 698005) IFS=
    [[ $# = 2 ]] && p[$1]=$2
    echo "hex:${p[*]}"
}
check_case guards $t/whole_program_generic_guards_fixture.tower "" $(guard) $(guard 0 643930) $(guard) $(guard 1 723930) $(guard) \
    $(guard 2 6f80ff) $(guard 2 6f8002) $(guard 3 75ff80) $(guard 3 75ff7f) $(guard 3 750000) $(guard 3 750001) $(guard) \
    $(guard 4 73007f) $(guard 4 730080) $(guard 4 73ff82) $(guard 4 73ff81) $(guard) $(guard 5 77007f) $(guard 5 770080) \
    $(guard 5 77ffff) $(guard 5 77ff80) $(guard) $(guard 6 663630) $(guard 6 663030) $(guard) $(guard 7 673630) $(guard 7 673030) \
    $(guard 7 670031) $(guard 8 69ffff) $(guard 8 690000) $(guard) sweep:$(guard)
check_case base64 scaffolding/examples/base64/main.tower "" catdogx catdigx catdigx catdogx cat '' catdogx
check_case base64_unoptimized scaffolding/examples/base64/main.tower --no-optimize catdogx catdigx catdigx catdogx
check_case fruit_stand_unoptimized scaffolding/examples/fruit_stand/main.tower --no-optimize $'03\n04\n' $'04\n04\n' $'04\n04\n' $'04\n03\n' $'03\n04\n'
# The second edit relabels an old join before the final signal try.
check_case schedule_relabel $t/whole_program_generic_schedule_relabel_fixture.tower "" hex:00 hex:01 hex:20
# Deleting two posts per iteration leaves disjoint permit counts at each shared site.
check_case schedule_permits $t/whole_program_generic_schedule_permits_fixture.tower "" hex:5880 hex:5980 hex:5880 hex:587f hex:5981 hex:5901 hex:5801 hex:5800 '' hex:5880 hex:59802b hex:58802b hex:59802b
mode=signal_rejoin check_case multiple_signals $t/whole_program_generic_multiple_signals_fixture.tower "" hex:0180 hex:0080 hex:0180 hex:0003 hex:0107 sweep:hex:0001 sweep:hex:0101
# A shifted signal try rejoins after a new visit to its handle producer.
# Change the new producer and the displaced one separately, then resize.
check_case signal_reader $t/whole_program_generic_signal_reader_fixture.tower "" 00 10 00 10 11 10 00 01 00 100 10 110 10 00
# Guest threads: digit edits keep the schedule and repair in place; adding or
# removing a worker runs the changed schedule from the first changed decision
# until the old schedule rejoins. The first worker waits while it holds a gate,
# so the others queue on it.
if [[ $suffix = host-linux-x64 ]]; then
    check_case threads $t/whole_program_generic_threads_fixture.tower "" 123 124 1234 12 x12 '' 9 123 923 1203 123
    # Y2 and X2 deadlock on different visits to the same wait. X1 unblocks.
    check_case permit_wait $t/whole_program_generic_permit_wait_fixture.tower "" Y- X- Y- X+ Y- Y+ X- X+ X- Y+ Y2 X2 Y2 X1 Y-
    # A fault after a wait: the fix resumes the worker after its wait.
    check_case thread_fault $t/whole_program_generic_thread_fault_fixture.tower "" 12 17 16 71 61 19 15 91 51 177 167 '' 7 12
    # At least 128 workers started and joined one after another: each reuses the
    # previous one's stack. Before that, the 128th worker trapped.
    check_case thread_reuse $t/whole_program_generic_thread_reuse_fixture.tower "" abc abd abcd ab '' xbc abc
    # 130 workers live at once: the 128th to 130th starts return null (SCHED
    # rule 12) and the fixture checks it. Each leading + joins one worker
    # before the 128th start, so a start switches between null and a thread.
    mode=recorded
    check_case thread_limit $t/whole_program_generic_thread_limit_fixture.tower "" abc abd +bc abc ++c +++ '' +bc abc
    # The heap rule all engines share: first fit in 16-byte spans, freed
    # ranges reused, a reallocation in place within its span, null past the
    # 256 MiB heap. The fixture checks every address against its model of
    # the rule (its plain module uses the platform allocator). Edits insert
    # and remove allocation and release pairs (e5, Y: 1 MiB) at the start,
    # middle and end; the inserted X releases what a later release names.
    check_case heap $t/whole_program_generic_heap_fixture.tower "" abcdA0eBt1fYgC2hIJt3QzRY4Xab Yabcde5A0eBt1fYgC2hIJt3QzRY4Xab \
        abcdA0eBt1fYgC2hYIJt3QzRY4XabY abcdA0eBt1fYgC2hIJt3QzRY4Xab tatbt0t1Yt tatbtaX0t1Yt tatbt0t1Yt a#b#c#dYe aXa#b#c#dYe \
        aAAAAAbBBBBB0AAAcCCC hhhIJKQRS0IIJJ '' abcdA0eBt1fYgC2hIJt3QzRY4Xab
    mode=revisions
fi
# Shared fixtures from the recorded-shape lane. Each takes the inputs
# its receipt used (literal lists, revision lists and a sweep around each
# recorded image), then a shared set of changed, longer, shorter, empty and
# multi-line images. A fixture that reads a fixed record past a short image
# reads uninitialized stack in its oracle, so it takes full-length images.
shared_fixtures=true
edits=('AB#X12aZ' 'XB#X12aZ' 'AB#X12aZ9876543210' 'A' '' $'AB#X1\n\nBZ' 'A#X12aZ' 'AB#X12aZ')
full=('AB#X12aZ9876543210' 'XB#X12aZ9876543210' 'AB#X12aZ98765432109' 'AZ#X12aZ98765432109' 'AB#X12aZ9876543210')
repeat() { local i; for ((i = 0; i < $2; i++)); do printf %s "$1"; done; }
# Storage that an edit leaves behind stays within the history allowance:
# set blocks kept in old page groups, the page groups of many small edits
# and the partial blocks of a deletion. The last guest mixes every kind.
check_case copied_block $t/whole_program_copied_block_fixture.tower "" 100 60 100 65 130 128 30 100 128 30 0 128
typed=()
for ((i = 1; i <= 24; i++)); do typed+=("$(repeat F $i)"); done
for ((i = 3; i <= 24; i += 3)); do typed+=("$(repeat "<" $i)$(repeat F $((24-i)))"); done
check_case typed_copies $t/whole_program_typed_copies_fixture.tower "" "${typed[@]}"
text=$(repeat abcdefghijklmnopqrstuvwxyz 5)
check_case deleted_middle $t/whole_program_deleted_middle_fixture.tower "" "$text" "${text:0:33}${text:97}" "$text" "${text:0:30}${text:98}" "$text$text" "$text"
check_case storage_mix $t/whole_program_storage_mix_fixture.tower "" hex:464673595e58 hex:466d73595e58 hex:466d73595e5877475d hex:595e5877475d hex:595e585d hex:59 hex:5979 hex:596b \
    hex:4c596b hex:7c594b hex:4c594b hex:404c594b46 hex:404c59446f67526b hex:404c594453586f67526b hex:404c445358556f67526b hex:404c58556f67526b \
    hex:406f67526b40 hex:406f676b40 hex:404c445358556f67526b737e7f hex:6f67526b737e7f hex:7a7b7c7d hex:7d7a hex:404c445358556f67526b \
    hex:404c445358556f67526b737e7f hex:737e7f hex:4c594b hex:4c59 hex:404c59446f67526b hex:4c59
# Framed streams: a 4-byte marker (IGR1 is quiet, IGC1 reports each frame on
# stderr), a 192-byte header and 57-byte frames; a 48-byte final frame is a query.
quiet=49475231$(repeat 01 1)$(repeat 00 191)
loud=49474331$(repeat 01 1)$(repeat 00 191)
frame=02$(repeat 0b 55)08
edited=08$(repeat 0b 55)08
second=07$(repeat 11 55)04
framed=(hex:$quiet hex:$loud$frame hex:$loud$frame$second hex:$loud$edited$second hex:$loud$edited hex:$loud$edited$second
    hex:$loud$frame$second hex:$quiet$frame$second hex:$loud$frame$(repeat 2a 20) hex:$quiet$(repeat 2a 48) hex:$quiet$frame$(repeat 2a 48)
    hex:$quiet sweep:hex:$loud$frame)
for fixture in live_heap quotient range_scan local_resize bulk_expression parity branch_arms typed_blocks loop_exit loop_store \
    store_value inactive_stack loop_decision literal_exit path_length final_iteration nested_loop inserted_visit growing_write \
    conditional_marker edited_pool frame_task nested_inputs serial_frames last_visit carried_results unrolled_results last_phi \
    loop_cleanup stack_phi wide_phi scalar_after slot_growth slot_worker local_release local_release_worker advanced_release \
    heap_entry incoming_slot grown_loop fill_exit retained_resize heap_regions heap_branches bypass bypass_worker shifted_release \
    switch_release conditional_release null_loop local_phi scalar_arm worker_select worker_phi worker_result worker_quotient \
    worker_loop_exit worker_parallel worker_posts worker_return worker_nested_return paired_phi store_phi direct_store literal_store \
    store_exit subtree frame_guard command_join stream_exit rot13 rot13_unoptimized rolling_hash bulk_hash bulk_hash_unoptimized \
    conditional_copy conditional_read jump_arm_inputs struct_return float_return framed_stream framed_worker framed_cleanup \
    framed_worker_exit fill_suffix fill_worker; do
    name=${fixture%_unoptimized}
    [[ $fixture = jump_arm_inputs ]] && name=jump_arm
    source=$t/whole_program_${name}_fixture.tower
    option=
    case "$fixture" in
        *_unoptimized|struct_return|float_return|jump_arm_inputs) option=--no-optimize;;
    esac
    more=()
    case "$fixture" in
        literal_exit) more=('D_ABCDEFG' 'Z_ABCDEFG' 'Y_ABCDEFG' 'Y_ABCXEFG' 'D_ABCXEFG' 'Z_ABCXEFG' 'D_ABCXEFG' 'D_ABCDEFG' 'DCABCDEFG' 'ZCABCDEFG' 'YCABCDEFG' 'YCABCXEFG' 'DCABCXEFG' 'ZCABCXEFG' 'DCABCXEFG' 'DCABCDEFG' sweep:'D_ABCDEFG');;
        path_length) more=('AFAABCDE' 'BFAABCDE' 'BFFABCDE' 'AFFABCDE' 'BFFABCDE' 'BFAABCDE' 'AFAABCDE' 'AFAABCDEA' 'BFAABCDEA' 'BFFABCDEA' 'AFFABCDEA' 'BFFABCDEA' 'BFAABCDEA' 'AFAABCDEA' 'AHAABCDEFG' 'BHAABCDEFG' 'BHHABCDEFG' 'AHHABCDEFG' 'BHHABCDEFG' 'BHAABCDEFG' 'AHAABCDEFG' sweep:'AFAABCDE');;
        quotient) more=('CBAB' 'DBAB' 'EBAB' 'BBAB' 'IBAB' 'CBAB' 'EBAB' 'DBAB' 'CBAB' 'DBAB' 'EBAB' sweep:'CBAB');;
        range_scan) more=('CAABCDEFGHI' 'DAABCDEFGHI' 'DAABCDEFGHI' 'CAABCDEFGHI' 'DAABCDEFGHI' 'DIBDCAFEEG' 'FIBDCAFEEG' 'FIBDCAFEEG' 'DIBDCAFEEG' 'FIBDCAFEEG' sweep:'CAABCDEFGHI');;
        advanced_release) more=(sweep:hex:0009);;
        local_release|local_release_worker) more=('ABCDE' 'BBCDE' 'BBCDF' 'ABCDF' 'ABCDE' 'BDCGH' 'ADCGH' 'BBCDE' 'ABCDE' 'ABADE' 'BBADE' 'BDADF' 'ADADF' 'ABADF' 'BBADE' 'ABADE' sweep:'ABCDE');;
        local_resize) more=('BBCDE' 'ABCDE' 'ABCDF' 'BBCDF' 'BBCDG' 'ABCDG' 'ABCDE' 'BBCDE' sweep:'BBCDE');;
        nested_inputs) more=('B' 'A' 'B' 'A' 'C' 'B' 'C' 'B' 'C' 'AD' 'C' 'AD' 'AC' 'BA' 'AC' 'BA' 'B' 'A' 'C' 'B' 'C' 'A' 'C' 'B' 'A' 'C' 'B' 'A' 'CC' 'BA' 'CA' 'AC' 'CB' 'CA' 'AA' 'CB' 'CCB' 'CBC' 'CCA' 'BAC' 'ACA' 'CAB' 'ABB' 'BA' 'B' 'BC' 'BA' 'B' 'BC' 'AB' 'AC' 'C' 'AB' 'AC' 'C' 'B' 'CC' 'AA' 'C' 'CC' 'AA' 'AA' 'CC' 'AA' 'CC' 'C' 'CA' 'BB' 'BBB' 'BBC' 'CAC' 'CC' 'BBB' sweep:'B');;
        inserted_visit) more=('AHDEJ' 'DBDEJ' 'DBDEJ' 'DBDFJ' 'ABDFJ' 'AHDEJ' 'DBDEJ' 'DHDEJ' 'AHDEJ' 'AHDEJ' 'EEDEJ' 'ADDGJ' 'AHDEJ' 'EEDEJ' 'AHDEJ' 'AHDEJ' 'ABDEJ' 'DBDEJ' 'AHDEJ' 'AHDEJ' 'CBDEJ' 'DHDEJ' 'AHDEJ' sweep:'AHDEJ');;
        growing_write) more=('A' 'AB' 'AC' 'A' 'AB' 'ABC' 'AB' 'ABB' 'ABC' 'A' 'AB' 'A' 'ABCD' 'ABCDEF' 'ABCDEFGH' 'A' 'ABCD' sweep:'A');;
        conditional_marker) more=('AA' 'A' 'AA' 'A' 'BB' 'B' 'BB' 'A' 'AA' 'A' sweep:'AA');;
        edited_pool) more=('AA' 'A' 'A' 'B' 'C' 'A' 'B' 'A' 'BB' 'AA' 'BB' 'AA' 'BB' 'A' 'AAB' 'AAA' 'AAB' sweep:'AA');;
        fill_suffix|fill_worker) more=(sweep:hex:004128);;
        loop_exit) more=(ABC AXC A ABC ABC);;
        loop_decision) more=('GABEH' 'DABEH' 'DDBEH' 'DABEH' 'GABEH' 'GABFH' 'DABFH' 'DDBFH' 'DABFH' 'GABFH' sweep:'GABEH');;
        final_iteration) more=('7ABECBEDFHFH' '7ABCCBEDFHFH' '7ABECBEDFHFH' '7ABCCBEDFHFH' '7ABECBEDFHFH' '2CFEECACBDDD' '2CFDECACBDDD' '2ZFDECACBDDD' '2ZFEECACBDDD' '2CFEECACBDDD' '6BBBBBBBEEDA' '6BBBBBBBDEDA' '6BBBBBBBBEDA' '6BBBBBBBEEDA' '4BBBBFCBAECC' '4BBBBBCBACCC' '4BBBBCCBAECC' '4BBBBFCBAECC' '4BBBBBCBEAFD' '4BBBBECBDAFD' '4BBBBCCBEAFD' '4BBBBBCBEAFD' '4BBFBBFBCCAC' '4BBDBBABCCAC' '4BBFBBDBCCAC' '4BBFBBFBCCAC' '3FDEAACDAAAD' '3FDDAACDAAAD' '3FDBAACDAAAD' '3FDDAACDAAAD' '3FDEAACDAAAD' '5FDECEAFAFFC' '5FDEBEAFAFFC' '5FDEAEAFAFFC' '5FDFBEAFAFFC' '5FDECEAFAFFC' '7DABBCEBCEDE' '7DAEBCEBCEDE' '7DABBCEBCEDE' '7DACBCEBCEDE' '7DABBCEBCEDE' '3AFEAAEBDABD' '3AFEABEBDABD' '3AFEEBEBDABD' '3AFEAAEBDABD' sweep:'7ABECBEDFHFH');;
        nested_loop) more=('7BCABCDEFG' '7BCCBCDEFG' '0BCCBCDEFG' '7BCABCDEFG' '0BCABCDEFG' '7BCCBCDEFG' '7BCBCBBBAA' '0LGBCABABC' '0KLABBBCAA' '6GEBBACABA' '3HBABBACBB' '7BCBCBBBAA' '7BCACAABCA' '7GCAAACABB' '3KHABBBBCC' '7GCAAACABB' '7BCACAABCA' sweep:'7BCABCDEFG');;
        inactive_stack) more=(GABCDEFGHI GBBCDEFGHI CBBCDEFGHI CABCDEFGHI GABCDEFGHI GABCDEFGHJ CABCDEFGHJ CABCDEFGHI GABCDEFGHI GBBCDEFGHJ CBBCDEFGHJ GBBCDEFGHI GABCDEFGHI);;
        loop_store) more=(GDDEH ADDEH EDDEH ADDEH FDDEH DDDEH EEFEH EDDEH GDDEH GDDEH);;
        store_value) more=(GDDEH ADDEH EDDEH ADDEH FDDEH DDDEH EEFEH EDDEH GDDEH GDDEH);;
        carried_results) more=(7ABCDEFGHI 4ABCDEFGHI 0ABCDEFGHI 4ABCDEFGHI 7ABCDEFGHI 0ABCDEFGHI 7ABCDEFGHI 5ABCDEFGHI 7ABCDEFGHI 1ABCDEFGHI 4ABCDEFGHI 0ABCDEFGHI 7ABCDEFGHI 3ABCDEFGHI 0ABCDEFGHI 4BCDEFGHIJ 1CDEFGHIJK 3DEFGHIJKL 7EFGHIJKLM);;
        unrolled_results) more=(7ABCDEFGHI 4ABCDEFGHI 0ABCDEFGHI 4ABCDEFGHI 7ABCDEFGHI 0ABCDEFGHI 7ABCDEFGHI 5ABCDEFGHI 7ABCDEFGHI 1ABCDEFGHI 4ABCDEFGHI 0ABCDEFGHI 7ABCDEFGHI 3ABCDEFGHI 0ABCDEFGHI 4BCDEFGHIJ 1CDEFGHIJK 3DEFGHIJKL 7EFGHIJKLM);;
        last_visit) more=(AAACEG ZZACEG BBACEG AAACEG ZZACEG ZZACEG ZAACEG AZACEG AAACEG GGACEG AAACEG);;
        last_phi) more=(A4BDFHGDDEH G4BDFHGDDEH H4BDFHGDDEH A4BDFHGDDEH E4BDFHGDDEH A4BDFHGDDEH G4BDFHGDDEH G4BEFHGDDEH H4BEFHGDDEH A4BEFHGDDEH A4BEFHGDDEH A4BDFHGDDEH A4BDFHADDEH G4BDFHADDEH A4BDFHADDEH G4BDFHADDEH G4BDFHADDEH G4BDFHGDDEH A4BDFHGDDEH);;
        stack_phi) more=(sweep:hex:00031111);;
        wide_phi) more=(sweep:hex:00031111);;
        scalar_after) more=(sweep:hex:00031111);;
        loop_cleanup) more=(ABCDE AB ABCDE ABCDE A ABCDE BCDEF B BCDEF);;
        slot_growth|slot_worker) more=('ADE' 'AAE' 'AAF' 'ADF' 'AAG' 'ADG' 'ADE' 'HAE' 'DAE' 'DAF' 'HAF' 'HAG' 'DAG' 'HAE' sweep:'ADE');;
        fill_exit) more=(sweep:'ACEGIKMO');;
        grown_loop) more=(sweep:hex:0d152237);;
        retained_resize) more=(sweep:hex:0d152237);;
        heap_regions) more=(sweep:hex:0000);;
        heap_branches) more=(sweep:hex:0000);;
        bypass) more=(sweep:hex:01020011);;
        subtree) more=(sweep:hex:00000000);;
        shifted_release) more=(sweep:hex:0000);;
        switch_release) more=(sweep:hex:0308);;
        conditional_release) more=(sweep:hex:0308);;
        null_loop) more=(sweep:hex:01044d14);;
        local_phi) more=(sweep:hex:00031111);;
        scalar_arm) more=(sweep:hex:00031111);;
        paired_phi) more=(sweep:hex:00031111);;
        store_phi) more=(sweep:hex:00031111);;
        direct_store) more=(sweep:hex:00031111);;
        literal_store) more=(sweep:hex:00031111);;
        store_exit) more=(sweep:hex:01044d14);;
        frame_guard) more=(sweep:'A');;
        command_join) more=(sweep:hex:0c0301);;
        stream_exit) more=(sweep:hex:01044d14);;
        rot13_unoptimized) more=(sweep:'!');;
        bulk_hash) more=('AAAAAAAAAAAAA' 'AAAAAAAAA' 'AAAAAAAAA' 'AAAAA' '' 'AAAAA' 'AAAAAAAAA' 'AAAAAAAAAAAAA' 'AAAAAAAAA' 'AAAAAAAAA' 'abcdefghij' 'ab' 'ab' 'abcdefg' 'abcdefghij' 'abcdefghij' 'BB' '' 'CCCCCC' sweep:'AAAAAAAAAAAAA' sweep:'AAAAAA' sweep:'AB');;
        bulk_hash_unoptimized) more=('AAAAAAAAAAAAA' 'AAAAAAAAA' 'AAAAAAAAA' 'AAAAA' '' 'AAAAA' 'AAAAAAAAA' 'AAAAAAAAAAAAA' 'AAAAAAAAA' 'AAAAAAAAA' 'abcdefghij' 'ab' 'ab' 'abcdefg' 'abcdefghij' 'abcdefghij' 'BB' '' 'CCCCCC' sweep:'AAAAAAAAAAAAA' sweep:'AAAAAA' sweep:'AB');;
        rolling_hash) more=('abc' 'ab' 'abc' 'abc' 'abd' 'ab!' '' '' 'ab!' 'abc' 'abcdef' 'ab' 'a' 'abc' 'abcd' '1Za' '1?3' '1Za' '1Za' '1Za' '1?3' '1Za' '1Za' 'AFAABCDE' 'BFAABCDE' 'BFFABCDE' 'AFFABCDE' 'BFFABCDE' 'BFAABCDE' 'AFAABCDE' 'AFAABCDEA' 'BFAABCDEA' 'BFFABCDEA' 'AFFABCDEA' 'BFFABCDEA' 'BFAABCDEA' 'AFAABCDEA' 'AHAABCDEFG' 'BHAABCDEFG' 'BHHABCDEFG' 'AHHABCDEFG' 'BHHABCDEFG' 'BHAABCDEFG' 'AHAABCDEFG' 'D_ABCDEFG' 'Z_ABCDEFG' 'Y_ABCDEFG' 'Y_ABCXEFG' 'D_ABCXEFG' 'Z_ABCXEFG' 'D_ABCXEFG' 'D_ABCDEFG' 'DCABCDEFG' 'ZCABCDEFG' 'YCABCDEFG' 'YCABCXEFG' 'DCABCXEFG' 'ZCABCXEFG' 'DCABCXEFG' 'DCABCDEFG' 'GABEH' 'DABEH' 'DDBEH' 'DABEH' 'GABEH' 'GABFH' 'DABFH' 'DDBFH' 'DABFH' 'GABFH' '7ABECBEDFHFH' '7ABCCBEDFHFH' '7ABECBEDFHFH' '7ABCCBEDFHFH' '7ABECBEDFHFH' '2CFEECACBDDD' '2CFDECACBDDD' '2ZFDECACBDDD' '2ZFEECACBDDD' '2CFEECACBDDD' '6BBBBBBBEEDA' '6BBBBBBBDEDA' '6BBBBBBBBEDA' '6BBBBBBBEEDA' '4BBBBFCBAECC' '4BBBBBCBACCC' '4BBBBCCBAECC' '4BBBBFCBAECC' '4BBBBBCBEAFD' '4BBBBECBDAFD' '4BBBBCCBEAFD' '4BBBBBCBEAFD' '4BBFBBFBCCAC' '4BBDBBABCCAC' '4BBFBBDBCCAC' '4BBFBBFBCCAC' '3FDEAACDAAAD' '3FDDAACDAAAD' '3FDBAACDAAAD' '3FDDAACDAAAD' '3FDEAACDAAAD' '5FDECEAFAFFC' '5FDEBEAFAFFC' '5FDEAEAFAFFC' '5FDFBEAFAFFC' '5FDECEAFAFFC' '7DABBCEBCEDE' '7DAEBCEBCEDE' '7DABBCEBCEDE' '7DACBCEBCEDE' '7DABBCEBCEDE' '3AFEAAEBDABD' '3AFEABEBDABD' '3AFEEBEBDABD' '3AFEAAEBDABD' '7BCABCDEFG' '7BCCBCDEFG' '0BCCBCDEFG' '7BCABCDEFG' '0BCABCDEFG' '7BCCBCDEFG' '7BCBCBBBAA' '0LGBCABABC' '0KLABBBCAA' '6GEBBACABA' '3HBABBACBB' '7BCBCBBBAA' '7BCACAABCA' '7GCAAACABB' '3KHABBBBCC' '7GCAAACABB' '7BCACAABCA' 'CBAB' 'DBAB' 'EBAB' 'BBAB' 'IBAB' 'CBAB' 'EBAB' 'DBAB' 'CBAB' 'DBAB' 'EBAB' 'CAABCDEFGHI' 'DAABCDEFGHI' 'DAABCDEFGHI' 'CAABCDEFGHI' 'DAABCDEFGHI' 'DIBDCAFEEG' 'FIBDCAFEEG' 'FIBDCAFEEG' 'DIBDCAFEEG' 'FIBDCAFEEG' 'BBCDE' 'ABCDE' 'ABCDF' 'BBCDF' 'BBCDG' 'ABCDG' 'ABCDE' 'BBCDE' 'ABCDE' 'BBCDE' 'BBCDF' 'ABCDF' 'ABCDE' 'BDCGH' 'ADCGH' 'BBCDE' 'ABCDE' 'ABADE' 'BBADE' 'BDADF' 'ADADF' 'ABADF' 'BBADE' 'ABADE' 'ADE' 'AAE' 'AAF' 'ADF' 'AAG' 'ADG' 'ADE' 'HAE' 'DAE' 'DAF' 'HAF' 'HAG' 'DAG' 'HAE' 'B' 'A' 'B' 'A' 'C' 'B' 'C' 'B' 'C' 'AD' 'C' 'AD' 'AC' 'BA' 'AC' 'BA' 'B' 'A' 'C' 'B' 'C' 'A' 'C' 'B' 'A' 'C' 'B' 'A' 'CC' 'BA' 'CA' 'AC' 'CB' 'CA' 'AA' 'CB' 'CCB' 'CBC' 'CCA' 'BAC' 'ACA' 'CAB' 'ABB' 'BA' 'B' 'BC' 'BA' 'B' 'BC' 'AB' 'AC' 'C' 'AB' 'AC' 'C' 'B' 'CC' 'AA' 'C' 'CC' 'AA' 'AA' 'CC' 'AA' 'CC' 'C' 'CA' 'BB' 'BBB' 'BBC' 'CAC' 'CC' 'BBB' 'AA' 'A' 'AA' 'A' 'BB' 'B' 'BB' 'A' 'AA' 'A' 'AA' 'A' 'A' 'B' 'C' 'A' 'B' 'A' 'BB' 'AA' 'BB' 'AA' 'BB' 'A' 'AAB' 'AAA' 'AAB' 'A' 'AB' 'AC' 'A' 'AB' 'ABC' 'AB' 'ABB' 'ABC' 'A' 'AB' 'A' 'ABCD' 'ABCDEF' 'ABCDEFGH' 'A' 'ABCD' 'AHDEJ' 'DBDEJ' 'DBDEJ' 'DBDFJ' 'ABDFJ' 'AHDEJ' 'DBDEJ' 'DHDEJ' 'AHDEJ' 'AHDEJ' 'EEDEJ' 'ADDGJ' 'AHDEJ' 'EEDEJ' 'AHDEJ' 'AHDEJ' 'ABDEJ' 'DBDEJ' 'AHDEJ' 'AHDEJ' 'CBDEJ' 'DHDEJ' 'AHDEJ' sweep:'abc' sweep:'car' sweep:'');;
        conditional_copy) more=('!BC' '!BZ' 'aBZ' '!BZ' '!BZ' sweep:'!BC' sweep:'aBC' sweep:'aBC-');;
        conditional_read) more=('!BC' '!BC' '!DC' 'aBC' '!BC' '!' '!B' '!BC' '!BC' '!' 'a' '!' 'bX' '!X' '!XY' 'aX' 'bX' sweep:'!BC' sweep:'aBC' sweep:'a');;
        jump_arm_inputs) more=('aBB' '!BB' '!DB' 'aDB' '!?C' '!?C' 'aBB' 'aBBx' 'aBBxy' 'aBB' 'aBBxy' 'aBBxy' sweep:'aBB');;
        struct_return) more=(LabcdefghijklmnopqrstuvwxABCDEFGHIJKLMNOPQRSTUVWX LabcdefghijklmnopqrstuvwxABCDEFGHIJKLMNiPQRSTUVWX
            RabcdefghijklmnopqrstuvwxABCDEFGHIJKLMNiPQRSTUVWX RabcdefghijklmnopqrstuvwxABCDEFGHIJKLMNiPQRSTUVWj
            LabcdefghijklmnopqrstuvwxABCDEFGHIJKLMNOPQRSTUVWX);;
        float_return) more=(LabcdWXYZ LabcdWX!Z RabcdWX!Z 'RabcdWX!?' LabcdWXYZ);;
        framed_*|serial_frames) more=("${framed[@]}");;
    esac
    case "$fixture" in
        branch_arms|typed_blocks|float_return|struct_return) check_case "$fixture" "$source" "$option" "${more[@]}" "${full[@]}";;
        *) check_case "$fixture" "$source" "$option" "${more[@]}" "${edits[@]}";;
    esac
done

finish_cases

# The shared-heap interval API (native_generic_intervals): a chain of
# recordings over one live heap, corrections passed on between them,
# previews, failed recordings, and loans that a guest grows or releases.
"$tc" "$f/intervals.tower" "${flags[@]}" -o "$work/intervals.o"
for guest in live_heap borrowed_span; do
    "$tc" "$t/whole_program_${guest}_fixture.tower" "${flags[@]}" "${numeric[@]}" --execution-profile "$work/profile" \
        -o "$work/$guest.interval.o"
    if [[ $suffix = host-linux-x64 ]]; then
        "$tc" --sysroot "$sdk" --link-executable "$work/intervals.o" --link "$work/$guest.interval.o" --link "$work/runtime.o" \
            --link "$work/platform-worker.o" --link "$work/platform-memory.o" -o "$work/$guest.intervals"
        "$work/$guest.intervals" "$guest"
    else
        wasm-ld --no-entry --stack-first -z stack-size=1048576 --initial-memory=67108864 --max-memory=1073741824 --export=main --export=malloc --allow-undefined \
            "$work/intervals.o" "$work/$guest.interval.o" "$work/runtime.o" "$work"/libc/*.obj "$builtins" -o "$work/$guest.intervals.wasm"
        node scaffolding/tests/native_opcodes/wasm_host.mjs "$work/$guest.intervals.wasm" "$guest"
    fi
    echo "$guest intervals: passed"
done
echo "native generic checks passed for $target"
