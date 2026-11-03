#!/usr/bin/env bash
# Maps the physical slots of the Butterfly Dock to USB paths.
# Move one tracker through the slots in order: the script waits for it to show up,
# records the path, then waits for it to leave. Trackers already plugged are ignored.
# Usage: butterfly-dock-map.sh [slots] [output file]
set -u

SLOTS=${1:-10}
OUT=${2:-./dock-slots.txt}
. "$(dirname "$(readlink -f "$0")")/butterfly-lib.sh"

dock=$(find_hub) || exit 1
echo "dock at $dock: $(rd "$USB/$dock/product")"

# Butterfly trackers under the dock, app or bootloader
trackers() {
  for d in "$USB/$dock".*; do
    id=$(basename "$d")
    [[ "$id" == *:* ]] && continue
    p=$(rd "$d/idVendor"):$(rd "$d/idProduct")
    [ "$p" = 1209:7692 ] || [ "$p" = 1209:7693 ] && echo "$id"
  done | sort
}

ignored=$(trackers)
[ -z "$ignored" ] || echo "ignoring what is plugged now: $(echo "$ignored" | tr '\n' ' ')"
new() { comm -13 <(echo "$ignored") <(trackers); }

: > "$OUT"
for ((slot = 1; slot <= SLOTS; slot++)); do
  echo "slot $slot: plug the tracker in (q + enter to skip)"
  found=
  while [ -z "$found" ]; do
    found=$(new | head -n1)
    [ -n "$found" ] && break
    if read -r -t 0.3 answer && [ "$answer" = q ]; then break; fi
  done
  if [ -z "$found" ]; then
    echo "  skipped"
  else
    echo "  slot $slot = ${found#"$dock".}"
    echo "$slot ${found#"$dock".}" >> "$OUT"
    echo "  unplug it"
    while [ -n "$(new)" ]; do sleep 0.2; done
  fi
done

echo
echo "slot path (under the dock)"
cat "$OUT"
echo "saved to $OUT"
