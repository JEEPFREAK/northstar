#!/usr/bin/env bash
# Install + enrol the Wazuh agent on a Linux lab host (offline, from the ns-tools ISO).
#
#   sudo ./install-wazuh-agent.sh <groups> [manager-ip]
#   sudo ./install-wazuh-agent.sh linux-servers,dmz,atk02
#
# Groups come from generated/telemetry/agent-plan.md. The enrolment password is
# prompted for (vault Doc row "Wazuh enrolment password"); it is never stored.
# Expects wazuh-agent_<version>_amd64.deb next to this script.
set -euo pipefail
groups=${1:?usage: install-wazuh-agent.sh <groups> [manager-ip]}
manager=${2:-10.10.50.10}
here=$(cd "$(dirname "$0")" && pwd)
[[ $EUID -eq 0 ]] || { echo "run with sudo" >&2; exit 1; }

deb=$(find "$here" -maxdepth 1 -name 'wazuh-agent_*_amd64.deb' | sort | tail -1)
[[ -n "$deb" ]] || { echo "no wazuh-agent_*_amd64.deb next to this script" >&2; exit 1; }
if dpkg -s wazuh-agent >/dev/null 2>&1; then
  echo "wazuh-agent already installed ($(dpkg-query -W -f='${Version}' wazuh-agent)). Remove it first if re-enrolling." >&2
  exit 1
fi
read -r -s -p "Wazuh enrolment password: " pw; echo
[[ -n "$pw" ]] || { echo "empty password" >&2; exit 1; }

echo "Installing $(basename "$deb") → manager $manager, groups $groups, name $(hostname)"
WAZUH_MANAGER="$manager" WAZUH_REGISTRATION_SERVER="$manager" WAZUH_REGISTRATION_PASSWORD="$pw" \
  WAZUH_AGENT_GROUP="$groups" WAZUH_AGENT_NAME="$(hostname)" dpkg -i "$deb"
unset pw
apt-mark hold wazuh-agent >/dev/null   # never upgraded mid-cohort (DEC-007)
systemctl daemon-reload
systemctl enable --now wazuh-agent

echo "Waiting for the connection…"
for _ in $(seq 1 30); do
  if grep -q "Connected to the server" /var/ossec/logs/ossec.log 2>/dev/null; then
    echo "OK: $(grep "Connected to the server" /var/ossec/logs/ossec.log | tail -1)"
    exit 0
  fi
  sleep 2
done
echo "Not connected after 60 s. Check: flows F09-F11 (tcp/1514-1515), the group exists on the manager, the password." >&2
tail -20 /var/ossec/logs/ossec.log >&2
exit 1
