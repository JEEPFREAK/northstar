#!/usr/bin/env bash
# Isolate one VM without stopping it (preserves memory for investigation):
# sets link_down=1 on every NIC — the virtual cable is unplugged, live.
# Works from any cluster node (uses the cluster API, so the VM may live elsewhere).
#
#   sudo ./isolate-vm.sh 301            # isolate now (no confirmation — it's an emergency tool)
#   sudo ./isolate-vm.sh 301 --restore  # plug back in (asks for confirmation)
set -euo pipefail
# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
ns_require_pve

id=${1:?usage: isolate-vm.sh VMID [--restore]}
mode=${2:-isolate}
# where does it actually run right now? (ask the cluster, not the registry)
node=$(pvesh get /cluster/resources --type vm --output-format json |
  python3 -c "import json,sys; print(next((r['node'] for r in json.load(sys.stdin) if r.get('vmid')==int(sys.argv[1])),''))" "$id")
[[ -n "$node" ]] || die "VM $id not found in the cluster"
[[ "$mode" == "--restore" ]] && ns_confirm RECONNECT

changed=0
while IFS=$'\t' read -r key val; do
  if [[ "$mode" == "--restore" ]]; then
    [[ "$val" == *link_down=1* ]] || continue
    new=$(sed -E 's/(^|,)link_down=1//; s/^,//' <<<"$val")
  else
    [[ "$val" == *link_down=1* ]] && continue
    new="$val,link_down=1"
  fi
  pvesh set "/nodes/$node/qemu/$id/config" "--$key" "$new" >/dev/null
  ns_log "$( [[ "$mode" == --restore ]] && echo RECONNECT || echo ISOLATE ) VM $id $(ns_name "$id") on $node $key"
  changed=$((changed + 1))
done < <(pvesh get "/nodes/$node/qemu/$id/config" --output-format json |
  python3 -c "import json,sys,re; c=json.load(sys.stdin); [print(f'{k}\t{v}') for k,v in sorted(c.items()) if re.fullmatch(r'net\d+',k)]")

echo "VM $id $(ns_name "$id") on $node: $changed NIC(s) changed."
pvesh get "/nodes/$node/qemu/$id/config" --output-format json |
  python3 -c "import json,sys,re; c=json.load(sys.stdin); [print(f'{k}: {v}') for k,v in sorted(c.items()) if re.fullmatch(r'net\d+',k)]"
