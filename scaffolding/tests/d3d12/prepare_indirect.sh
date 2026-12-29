#!/usr/bin/env bash
# Run at the checkout root. Only the built copies of the example are edited.
set -euo pipefail
out=$(realpath -m "${1:?output directory}")
mkdir -p "$out/oracles" "$out/guests"
app=scaffolding/examples/playground_indirect/main.tower
shaders=scaffolding/examples/shader_indirect/shaders
cc=bootstrap/linux-x64/towerc
flags=(--jobs 1 --foundation scaffolding/foundation.tower --target x86_64-pc-windows-msvc)

"$cc" --test scaffolding/tests/d3d12/sample_assets_test.tower --jobs 1 --foundation scaffolding/foundation.tower
"$cc" --test scaffolding/library/graphics/timestamp_range_test.tower --jobs 1 --foundation scaffolding/foundation.tower
"$cc" --test scaffolding/library/graphics/d3d12/frame_commands_test.tower --jobs 1 --foundation scaffolding/foundation.tower
"$cc" scaffolding/tests/d3d12/shared_sample.tower "${flags[@]}" --library -o "$out/provider.obj"
for shader in count flat_vertex flat_fragment triangle draw_color; do
    options=()
    case "$shader" in flat_vertex|triangle) options=(--flip-vert-y --hlsl-support-nonzero-basevertex-baseinstance --hlsl-basevertex-baseinstance-binding 1 0);; esac
    spirv-cross "$shaders/$shader.spv" --hlsl --shader-model 50 "${options[@]}" --output "$out/$shader.hlsl"
    spirv-cross "$shaders/$shader.spv" --reflect --output "$out/$shader.reflect.json"
done

make -C "$out/oracles" -f "$PWD/scaffolding/examples/native_gpu_indirect/Makefile" reference
for image in clear flat-zero flat-four triangle; do
    "$out/oracles/reference" "$image" 720 450 > "$out/oracles/$image.rgba"
done
for packet in three zero three_four; do
    "$out/oracles/reference" "$packet" > "$out/oracles/$packet.bin"
    cmp "$out/oracles/$packet.bin" "scaffolding/examples/shader_indirect/data/$packet.bin"
done

echo 'name,packet,image,wrong_binding' > "$out/cases.csv"
for layout in saved generated; do
    for color in flat uniform; do
        edits=(base zero four)
        if [[ $color == uniform ]]; then edits+=(offset wrong); fi
        for edit in "${edits[@]}"; do
            name=${layout}_${color}_${edit}
            guest="$out/guests/$name.tower"
            seed=true first=0 flat=true binding=1 packet=three image=flat-zero wrong=0
            if [[ $layout == generated ]]; then binding=0; fi
            if [[ $color == uniform ]]; then flat=false; image=triangle; fi
            case "$edit" in
                zero) seed=false; packet=zero; image=clear;;
                four) first=4; packet=three_four; if [[ $color == flat ]]; then image=flat-four; fi;;
                wrong) wrong=1; binding=$((1-binding));;
            esac
            sed -e "s/var draw_triangle = true;/var draw_triangle = $seed;/" \
                -e "s/var first_vertex: u32 = 0;/var first_vertex: u32 = $first;/" \
                -e "s/var flat_color = true;/var flat_color = $flat;/" \
                -e "s/pass, raster, 0, 1, uniform/pass, raster, 0, $binding, uniform/" "$app" > "$guest"
            if [[ $layout == generated ]]; then
                sed -i \
                    -e 's/gpu_shader(frame, "draw")/gpu_shader(frame, "count")/' \
                    -e 's/shader, "vertex_count"/shader, "main"/' \
                    -e 's/shader, flat_color ? "flat_vertex" : "uniform_vertex"/gpu_shader(frame, flat_color ? "flat_vertex" : "triangle"), "main"/' \
                    -e 's/shader, flat_color ? "flat_fragment" : "uniform_fragment"/gpu_shader(frame, flat_color ? "flat_fragment" : "draw_color"), "main"/' "$guest"
                grep -Fq 'gpu_shader(frame, "count")' "$guest"
                grep -Fq 'gpu_shader(frame, flat_color ? "flat_fragment" : "draw_color"), "main"' "$guest"
            fi
            if [[ $edit == offset ]]; then
                # A valid CBV at byte 256. Reading the zero at byte 0 changes the image.
                sed -i -e '/^var uniform: GpuBuffer/i var colors: u32[65] = default; colors[64] = uniform_rgb;' \
                    -e 's/GpuUniform, sizeof(u32), bits(void\*, \&uniform_rgb)/GpuUniform, sizeof(decltype(colors)), bits(void*, \&colors[0])/' \
                    -e 's/, uniform, 0, convert(u64/, uniform, 256, convert(u64/' "$guest"
                grep -Fq ', uniform, 256,' "$guest"
            fi
            if [[ $name == saved_flat_base ]]; then cmp "$app" "$guest"; fi
            "$cc" "$guest" "${flags[@]}" --emit object -o "$out/$name.obj"
            echo "$name,$packet,$image,$wrong" >> "$out/cases.csv"
        done
    done
done

"$cc" scaffolding/tests/gpu_timestamps/main.tower "${flags[@]}" --emit object -o "$out/timed.obj"
echo 'timed,three,flat-zero,0' >> "$out/cases.csv"
