#!/bin/sh
set -eu
BASE=/opt/deepds-next
WORK=/roms/nds/.deepds-next
mkdir -p "$WORK"
exec > /roms/nds/deepds-next.log 2>&1
ROM=$(readlink -f "$1")
[ -f "$ROM" ] || exit 1
OLD=/opt/drastic
printf 'DeepDS Next experimental\n'
echo 'ae9c215bdea88359cbcb3c259ce0d60a1f59986c  /opt/drastic/drastic' | sha1sum -c - || exit 1
for item in drastic system game_database.xml usrcheat.dat drastic_logo_0.raw drastic_logo_1.raw; do
 [ ! -e "$OLD/$item" ] || [ -e "$WORK/$item" ] || cp -R "$OLD/$item" "$WORK/$item"
done
for item in res config; do [ -e "$WORK/$item" ] || cp -R "$BASE/$item" "$WORK/$item"; done
cd "$WORK"
export HOME="$WORK" NDS_DEBUG_LEVEL=ERROR
for f in /sys/class/input/event*/device/name; do
 [ -r "$f" ] || continue
 case "$(cat "$f")" in *GA36*Gamepad*|*ga36*gamepad*) e=${f#/sys/class/input/}; export DEEPDS_INPUT=/dev/input/${e%%/*}; break;; esac
done
[ -n "${DEEPDS_INPUT:-}" ] || { echo 'GA36 gamepad not found'; exit 1; }
echo "Input: $DEEPDS_INPUT"
# Keep runner on system SDL and system ALSA.
SDL_VIDEODRIVER=kmsdrm SDL_KMSDRM_DEVICE_INDEX=1 /lib/ld-linux-armhf.so.3 "$BASE/runner" &
runner=$!
trap 'kill "$runner" 2>/dev/null || :; wait "$runner" 2>/dev/null || :' EXIT
trap 'exit 130' INT TERM
for i in 1 2 3 4 5; do [ ! -e /dev/shm/DEEPDS_NEXT_SHM ] || break; kill -0 "$runner" || exit 1; sleep 1; done
SDL_VIDEODRIVER=NDS LD_LIBRARY_PATH="$BASE/lib" /lib/ld-linux-armhf.so.3 "$WORK/drastic" "$ROM"
