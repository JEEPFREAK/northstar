.PHONY: check generate lint
check:
	python3 tools/ns.py check
generate:
	python3 tools/ns.py generate
lint:
	shellcheck -x -P SCRIPTDIR proxmox/*.sh tests/flowtest.sh generated/proxmox/*.sh telemetry/*.sh apps/noisemaker/*.sh
