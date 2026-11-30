#!/bin/bash
m=$PWD/modern/sys
l=$m/usr/lib/x86_64-linux-gnu
exec "$l/ld-linux-x86-64.so.2" --library-path "$l:$LD_LIBRARY_PATH" "$m/usr/bin/wlrctl" "$@"
