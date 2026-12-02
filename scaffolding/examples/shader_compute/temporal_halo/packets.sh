#!/usr/bin/env bash
# Run from the output directory after compiling oracle and draw_packet.
set -euo pipefail
review=$(realpath "$(dirname "$0")/../temporal_neighborhood")
(cd "$review" && sha256sum --check <<'SUMS'
0d256d4e78a28a79fc8aec127917587f6eb42568cffcf68c0aefa0526cbea8c3  reference.bin
b48dd5ddcbe5d215ca5af010b559ad4e79cb18804d757937c2ed6092f1a2fd47  cases.txt
SUMS
)
./oracle
cp "$review/cases.txt" .
export HALO_REFERENCE="$review/reference.bin"
i=0
while read -r extent pattern start rest; do
    mkdir -p "case-$i"
    (cd "case-$i" && HALO_WIDTH=${extent%x*} HALO_HEIGHT=${extent#*x} HALO_OFFSET=${start#offset=} ../draw_packet)
    ((i+=1))
done < cases.txt
