#!/usr/bin/env bash
# Run ON SOC-SIEM01 (as root) before any agent enrols. Creates every agent group named in
# generated/telemetry/agent-plan.csv and installs its shared agent.conf from agent-groups/<group>/.
# Also installs the lab's custom rules. Idempotent.
#
#   sudo ./create-groups.sh /path/to/agent-plan.csv
set -euo pipefail
plan=${1:?usage: create-groups.sh agent-plan.csv}
here=$(cd "$(dirname "$0")" && pwd)
[[ $EUID -eq 0 ]] || { echo "run as root on the manager" >&2; exit 1; }
[[ -x /var/ossec/bin/agent_groups ]] || { echo "not a Wazuh manager" >&2; exit 1; }

mapfile -t groups < <(python3 -c 'import csv,sys
print("\n".join(sorted({g for r in csv.DictReader(open(sys.argv[1])) for g in r["groups"].split(",")})))' "$plan")
for g in "${groups[@]}"; do
  if /var/ossec/bin/agent_groups -l 2>/dev/null | grep -qE "^\s*$g( |\$)"; then
    echo "group $g exists"
  else
    /var/ossec/bin/agent_groups -a -g "$g" -q && echo "created group $g"
  fi
  if [[ -f "$here/agent-groups/$g/agent.conf" ]]; then
    install -o wazuh -g wazuh -m 0660 "$here/agent-groups/$g/agent.conf" "/var/ossec/etc/shared/$g/agent.conf"
    echo "  agent.conf installed for $g"
  fi
done

if [[ -f "$here/manager/local_rules.xml" ]]; then
  install -o wazuh -g wazuh -m 0660 "$here/manager/local_rules.xml" /var/ossec/etc/rules/local_rules.xml
  echo "local_rules.xml installed"
fi
/var/ossec/bin/wazuh-analysisd -t && systemctl restart wazuh-manager && echo "manager restarted with new config"
