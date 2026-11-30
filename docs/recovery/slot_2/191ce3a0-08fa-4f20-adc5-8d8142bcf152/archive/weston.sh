source .local-check/record/env.sh
exec weston --config="$r/weston.ini" --socket=tower-wl --width=1280 --height=800 --use-pixman --debug
