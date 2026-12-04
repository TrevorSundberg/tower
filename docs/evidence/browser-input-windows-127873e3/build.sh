set -eu
packet=$(realpath docs/evidence/browser-input-windows-127873e3)
p=~/tower-browser-127873e3
for v in new old; do
  cd "$p/$v"
  b="$PWD/bootstrap/linux-x64"
  cp "$packet/bindings.tower" .
  exports=(canvas_input_{focus,key,motion,cancel} observer_{open,sample,x,y,dx,dy,focused,positioned})
  if [ "$v" = new ]; then
    cp "$packet/observer.tower" .
    exports+=(canvas_input_locked_motion observer_locked_dx observer_locked_dy)
  else
    sed '/^export fn observer_locked_/d' "$packet/observer.tower" > observer.tower
  fi
  "$b/towerc" bindings.tower --jobs 1 --interpret > "$packet/$v.mjs"
  "$b/towerc" observer.tower --jobs 1 --target wasm32-unknown-unknown --emit object -o observer.o
  clang-19 --target=wasm32-unknown-unknown -Wno-override-module -O2 -ffunction-sections -c "$b/share/tower/runtime-wasm32.ll" -o runtime.o
  wasm-ld-19 --no-entry "${exports[@]/#/--export=}" observer.o runtime.o -o "$packet/$v.wasm"
done