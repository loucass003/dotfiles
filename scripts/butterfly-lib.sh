# Shared helpers for the butterfly-* scripts. Source, don't run.
USB=${USB:-/sys/bus/usb/devices}
rd() { [ -r "$1" ] && tr -d '\n' <"$1" | sed 's/ *$//' || true; }

# The root hub of the charger has its own id, the sub-hubs under it are generic.
CHARGER_ID=1209:7694

# Sub-hub slots with no connector on this charger (<port>.<slot>): must stay empty.
UNUSED_SLOTS="4.1 4.4"

# Exactly one charger must be plugged in. HUB=<id> skips this.
find_hub() {
  local d found=()
  [ -n "${HUB:-}" ] && { echo "$HUB"; return; }

  for d in "$USB"/*; do
    [ "$(rd "$d/idVendor"):$(rd "$d/idProduct")" = "$CHARGER_ID" ] && found+=("${d##*/}")
  done

  if [ "${#found[@]}" -eq 1 ]; then echo "${found[0]}"; return; fi
  if [ "${#found[@]}" -gt 1 ]; then
    echo "found ${#found[@]} chargers: ${found[*]}; pick one with HUB=<id>" >&2
  else
    echo "no charger ($CHARGER_ID) found" >&2
  fi
  return 1
}
