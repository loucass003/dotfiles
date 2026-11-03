#!/usr/bin/env bash
# Flash every plugged Butterfly tracker in parallel (they go back to sleep ~1 min
# after being plugged, so no time to go one by one).
# Per tracker: serial "dfu" -> wait for its UF2 drive (resend dfu if none) ->
# copy firmware -> tracker reboots by itself.
# Usage: butterfly-flash.sh [firmware.uf2]
set -u

FW=${1:-/home/llelievr/Downloads/tracker_r9_2026-09-29.uf2}
TRIES=${TRIES:-4}     # dfu attempts per tracker
WAIT=${WAIT:-6}       # seconds to wait for the drive after each attempt
. "$(dirname "$(readlink -f "$0")")/butterfly-lib.sh"

[ -f "$FW" ] || { echo "firmware not found: $FW" >&2; exit 1; }

# drive (sdX) under a usb device, if any
drive_under() {
  local real b
  real=$(readlink -f "$USB/$1" 2>/dev/null) || return 0
  for b in /sys/block/sd*; do
    [ -e "$b" ] || continue
    [[ "$(readlink -f "$b")" == "$real"/* ]] && { echo "${b##*/}"; return; }
  done
}

flash_one() {
  local id=$1 tty name dev mnt reply t n
  tty=$(find "$USB/$id/" -maxdepth 4 -path '*/tty/ttyACM*' 2>/dev/null | head -n1); tty=${tty##*/}
  [ -n "$tty" ] || { echo "$id: no serial port"; return 1; }

  for ((n = 1; n <= TRIES; n++)); do
    stty -F "/dev/$tty" 115200 raw -echo 2>/dev/null
    if exec 3<>"/dev/$tty"; then
      printf 'dfu\r\n' >&3
      reply=$(timeout 0.5 cat <&3 | tr -d '\r' | tr '\n' ' ' | cut -c1-80)
      exec 3>&-
      echo "$id: dfu -> /dev/$tty (try $n)${reply:+, reply: $reply}"
    else
      echo "$id: cannot open /dev/$tty (try $n)"
    fi

    name=
    for ((t = 0; t < WAIT * 4; t++)); do
      name=$(drive_under "$id"); [ -n "$name" ] && break
      sleep 0.25
    done
    [ -n "$name" ] && break
  done
  [ -n "$name" ] || { echo "$id: no drive appeared"; return 1; }

  dev=/dev/$name; mnt=
  for ((t = 0; t < 40; t++)); do
    mnt=$(findmnt -n -o TARGET -S "$dev" || true)
    [ -n "$mnt" ] && break
    udisksctl mount -b "$dev" --no-user-interaction >/dev/null 2>&1 || true
    sleep 0.25
  done
  [ -f "$mnt/INFO_UF2.TXT" ] || { echo "$id: $name not a UF2 drive / mount failed"; return 1; }

  if cp "$FW" "$mnt/"; then
    echo "$id: $name flashed"
  else
    echo "$id: $name copy failed"; return 1
  fi
}

pids=(); ids=()
for d in "$USB"/*; do
  id=$(basename "$d")
  [[ "$id" == *:* ]] && continue
  [[ "$(rd "$d/product")" == Butterfly* ]] || continue
  flash_one "$id" &
  pids+=("$!"); ids+=("$id")
done
[ "${#pids[@]}" -gt 0 ] || { echo "no trackers plugged" >&2; exit 1; }
echo "started ${#pids[@]} trackers in parallel"

ok=0; bad=()
for i in "${!pids[@]}"; do
  if wait "${pids[$i]}"; then ok=$((ok + 1)); else bad+=("${ids[$i]}"); fi
done

echo
echo "flashed $ok / ${#pids[@]}"
[ "${#bad[@]}" -eq 0 ] || { echo "failed: ${bad[*]}"; exit 1; }
