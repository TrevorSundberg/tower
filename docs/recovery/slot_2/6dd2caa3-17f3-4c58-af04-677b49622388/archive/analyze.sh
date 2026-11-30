#!/bin/bash
set -euo pipefail
d=$PWD/.density
scratch=$d/decoded
mkdir -p "$scratch"
printf 'mode\tscale\ttag\tcolor\tdpr\tx\ty\tw\th\tsource\tpixels\tdifferent\tfirst\tmax_delta\n'
for run in "$d"/out/{diagnostic,observed,plain}-{1,1.5,2}; do
    name=${run##*/}; mode=${name%-*}; scale=${name##*-}
    while read -r tag color dpr x y w h format; do
        stem=$run/$tag-$color
        word=2643169; if [[ $color == green ]]; then word=5941784; fi
        reference=$scratch/$w-$h-$color.rgb
        if [[ ! -f $reference ]]; then "$d/oracle/cpu" "$w" "$h" "$word" > "$reference"; fi
        # Decode the CDP surface losslessly and crop on its device-pixel grid.
        python3 -c 'from PIL import Image; import sys; x,y,w,h=map(int,sys.argv[3:]); im=Image.open(sys.argv[1]); assert 0<=x<=x+w<=im.width and 0<=y<=y+h<=im.height; open(sys.argv[2],"wb").write(im.crop((x,y,x+w,y+h)).convert("RGB").tobytes())' "$stem.png" "$scratch/capture.rgb" "$x" "$y" "$w" "$h"
        if [[ $scale == 1 && $dpr == 1 && $tag != full ]]; then cmp "$scratch/capture.rgb" "$d/input/oracles/${w}x${h}-$color.cpu.rgb"; fi
        for source in screenshot texels; do
            if [[ $source == texels ]]; then
                [[ $mode == diagnostic ]] || continue
                test "$format" = rgba8unorm
                # mapAsync returned rows without their transport padding. Require opaque alpha.
                python3 -c 'from PIL import Image; import sys; w,h=map(int,sys.argv[3:]); data=open(sys.argv[1],"rb").read(); assert len(data)==4*w*h; im=Image.frombytes("RGBA",(w,h),data); assert im.getchannel("A").getextrema()==(255,255); open(sys.argv[2],"wb").write(im.convert("RGB").tobytes())' "$stem.texels" "$scratch/capture.rgb" "$w" "$h"
            fi
            rc=0; result=$("$d/oracle/compare" "$reference" "$scratch/capture.rgb") || rc=$?
            if [[ $rc != 0 && ( $source == texels || $rc != 1 ) ]]; then echo "failure $stem $source $rc $result" >&2; exit 1; fi
            printf '%s\t' "$mode" "$scale" "$tag" "$color" "$dpr" "$x" "$y" "$w" "$h" "$source"
            tr ' ' '\t' <<<"$result"
        done
    done < <(jq -r 'select(.kind=="capture") | [.tag,.color,.dpr,(.css[0]*.dpr|round),(.css[1]*.dpr|round),.canvas[],.format] | @tsv' "$run/run.jsonl")
done
for orange in "$scratch"/*-orange.rgb; do
    size=${orange##*/}; size=${size%-orange.rgb}; w=${size%-*}; h=${size#*-}
    "$d/input/oracles/checker" "$w" "$h" "$orange" "${orange%-orange.rgb}-green.rgb" >&2
done
