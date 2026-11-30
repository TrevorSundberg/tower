# Called from the capture harness after screencopy on a stable, floating frame.
if [[ $tag == resized || $tag == released || $tag == fresh ]]; then
 kill -STOP "$spid"; sleep .30
 before=$(wc -l <wayland.log)
 for fd in "/proc/$pid/fd/"*; do
   [[ $(readlink "$fd") == '/memfd:mesa-shared (deleted)' ]] || continue
   inode=$(stat -Lc %i "$fd")
   rg " $inode +/memfd:mesa-shared" "/proc/$spid/maps" >>"$tag.shared-maps"
   gzip -1c "$fd" >"$tag.${fd##*/}.$inode.bgrx.gz"
 done
 test "$before" = "$(wc -l <wayland.log)"
 kill -CONT "$spid"
fi
