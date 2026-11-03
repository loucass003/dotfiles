#!/usr/bin/env bash
# Draw the Butterfly tracker charger ports (occupied or not).
# Charger hub = parent of the SlimeNRF receiver. Slots = ports of its sub-hubs.
set -eu

. "$(dirname "$(readlink -f "$0")")/butterfly-lib.sh"
hub=$(find_hub)
[ -n "$hub" ] || { echo "charger hub not found (set HUB=<usb id> to override)" >&2; exit 1; }
nports=$(rd "$USB/$hub/maxchild")

# collect sub-hubs (children of charger hub with class 09), sorted by port
subs=()
for p in $(seq 1 "$nports"); do
  c="$hub.$p"
  [ -d "$USB/$c" ] || continue
  [ "$(rd "$USB/$c/bDeviceClass")" = 09 ] && subs+=("$p")
done

# slot state: prints "<serial>" if tracker, "-" if empty
slot() {
  local d="$USB/$hub.$1.$2"
  if [ -d "$d" ] && [[ "$(rd "$d/product")" == Butterfly* ]]; then
    local s; s=$(rd "$d/serial"); echo "${s: -4}"
  else
    echo "-"
  fi
}

echo "charger hub $hub ($nports ports)"
found=0
for d in "$USB/$hub".*; do
  [[ "${d##*/}" == *:* ]] && continue
  [[ "$(rd "$d/product")" == SlimeNRF* ]] || continue
  echo " P${d##*.} dongle ● $(rd "$d/product")"; found=1
done
[ "$found" = 1 ] || echo " no dongle on this hub"
echo

# header
line=" "
for s in "${subs[@]}"; do line+=$(printf "%-12s" "P$s sub-hub"); done
echo "$line"

occ=0; tot=0; bad=0
maxc=0
for s in "${subs[@]}"; do
  m=$(rd "$USB/$hub.$s/maxchild"); [ "$m" -gt "$maxc" ] && maxc=$m
done

for ((i = 1; i <= maxc; i++)); do
  line=" "
  for s in "${subs[@]}"; do
    m=$(rd "$USB/$hub.$s/maxchild")
    if [ "$i" -gt "$m" ]; then line+=$(printf "%-12s" ""); continue; fi
    if [[ " $UNUSED_SLOTS " == *" $s.$i "* ]]; then
      if [ -e "$USB/$hub.$s.$i" ]; then line+="$s.$i !       "; bad=1; else line+="$s.$i ×       "; fi
      continue
    fi
    r=$(slot "$s" "$i"); tot=$((tot + 1))
    if [ "$r" = "-" ]; then
      line+="$s.$i ○       "
    else
      occ=$((occ + 1)); line+="$s.$i ● $r  "
    fi
  done
  echo "$line"
done

echo
echo "● occupied (serial tail)   ○ empty / not enumerated   × no slot   ! unexpected device"
echo "$occ / $tot slots occupied"
[ "$bad" = 0 ] || echo "! device in a slot that should always be empty"
