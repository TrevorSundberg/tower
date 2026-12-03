#!/bin/sh
# Each differential starts a new compiler for a single small fixture.
exec "$TOWER_SHADER_COMPILER" "$@" --jobs 1
