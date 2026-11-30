# Tower 7f421589 source packet

Extract the packet and run `bash reconstruct.sh /path/to/new/clone`. An optional second argument accepts a Git remote or file URL containing the canonical base. The script verifies the packet, applies the binary delta to a temporary index and checks the detached worktree. The numbered transfer receipt records part number, byte offset, decoded length and SHA-256. The duplicate probe is excluded.

The delta base is 56aef33715973a0c058d4f8e71d382bd9721640b. The original commit records parent f07968304d33166ab47ae7dba538ffbc4decdd5b. Reconstruction from the base recovers the candidate tree and original commit bytes. The disposable clone records a shallow boundary when that parent is unavailable.
