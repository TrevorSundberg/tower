#!/bin/bash
set -eu
export ENVFILE=${ENVFILE:-/tmp/restore-28040b76/env}
source "$ENVFILE"
exec timeout -k 3 45 bash "$w/ev/cmd/run.sh" "$w/$1/Tower shaders" "$w/ev/$2" "$3"
