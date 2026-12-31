# Both differential runners build each guest in its own directory or
# file prefix. Hosts, runtime and input flags are ready before dispatch.
jobs_limit=${TOWER_BUILD_JOBS:-1}
[[ $jobs_limit =~ ^[1-9][0-9]*$ ]] || { echo "Invalid TOWER_BUILD_JOBS: $jobs_limit" >&2; exit 2; }
# Each child inherits this case's link inputs and oracle mode. Keep all
# diagnostics, including those from siblings still running after a failure.
declare -A cases=()
finish_case() {
    local pid status=0 name
    # Bash can omit jobs that finished before wait -n ran. Their individual
    # exit statuses still belong to the parent and must be checked.
    wait -n -p pid || status=$?
    if [[ ! -v pid ]]; then
        for pid in "${!cases[@]}"; do
            status=0
            wait "$pid" || status=$?
            break
        done
    fi
    name=${cases[$pid]}
    unset 'cases[$pid]'
    cat "$work/$name.log"
    if (( status )); then
        echo "$target case $name failed ($status), see $work/$name.log" >&2
        return "$status"
    fi
}
drain_cases() {
    local status=$?
    while (( ${#cases[@]} )); do finish_case || status=$?; done
    exit "$status"
}
trap drain_cases EXIT
check_case() {
    if (( ${#cases[@]} >= jobs_limit )); then finish_case; fi
    run_case "$@" >"$work/$1.log" 2>&1 &
    cases[$!]=$1
}
finish_cases() {
    while (( ${#cases[@]} )); do finish_case; done
    trap - EXIT
}
