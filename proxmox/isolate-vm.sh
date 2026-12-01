#!/usr/bin/env bash
# Isolate one VM without stopping it (preserves memory for investigation):
# sets link_down=1 on every NIC — the virtual cable is unplugged, live.
#
#   sudo ./isolate-vm.sh 301            # isolate now (no confirmation — it's an emergency tool)
#   sudo ./isolate-vm.sh 301 --restore  # plug back in (asks for confirmation)
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
ns_require_pve

id=${1:?usage: isolate-vm.sh VMID [--restore]}
mode=${2:-isolate}
ns_vm_exists "$id" || die "VM $id does not exist"
[[ "$mode" == "--restore" ]] && ns_confirm RECONNECT

changed=0
while IFS= read -r line; do
  key=${line%%:*}
  val=${line#*: }
  if [[ "$mode" == "--restore" ]]; then
    [[ "$val" == *link_down=1* ]] || continue
    new=$(sed -E 's/(^|,)link_down=1//; s/^,//' <<<"$val")
  else
    [[ "$val" == *link_down=1* ]] && continue
    new="$val,link_down=1"
  fi
  qm set "$id" "--$key" "$new" >/dev/null
  ns_log "$( [[ "$mode" == --restore ]] && echo RECONNECT || echo ISOLATE ) VM $id $(ns_name "$id") $key"
  changed=$((changed + 1))
done < <(qm config "$id" | grep -E '^net[0-9]+:')

echo "VM $id $(ns_name "$id"): $changed NIC(s) changed."
qm config "$id" | grep -E '^net[0-9]+:'
