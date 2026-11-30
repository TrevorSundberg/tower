The CPU archive requires the published Tower acceptance checkout and the native
Linux development SDK. Restore linux-application-objects-54eb1dbf.bundle over
6bf5d79d14e62c909e3e39b6bae85f26678d9862. With a clean checkout at the
advertised HEAD, run the CPU recipe from this extracted directory.

```sh
sha256sum --quiet -c SHA256SUMS
TOWER_SDK_ROOT=/tmp/tower12/sysroot bash CPU_REPLAY.sh "$CHECKOUT" "$NEW_OUTPUT"
```

Use the installed SDK root if it differs on your Linux host. The script
sets PATH and LD_LIBRARY_PATH. It checks the compiler resources and private
source hashes and rebuilds the sixteen-entry DSO. This CPU archive contains
the earlier private binding solely for the compiler control. The slot 11
declarations and hardware replay are pending.
