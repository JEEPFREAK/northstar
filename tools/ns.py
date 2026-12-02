#!/usr/bin/env python3
"""Northstar range: validate the registry and generate everything derived from it.

    python3 tools/ns.py check       # validate registry/northstar.yaml (exit 1 on errors)
    python3 tools/ns.py generate    # check, then rewrite generated/ and refresh doc blocks
    python3 tools/ns.py summary     # print counts and capacity

Only dependency: PyYAML (apt install python3-yaml  |  pip install pyyaml).
Generated files are overwritten every run. Docs in systems/ and network/ are
created once and then only the block between the GENERATED markers is refreshed,
so humans can write freely outside it.
"""
from __future__ import annotations

import csv
import io
import ipaddress
import sys
from collections import OrderedDict, defaultdict
from pathlib import Path

try:
    import yaml
except ImportError:  # pragma: no cover
    sys.exit("PyYAML missing: apt install python3-yaml  (or pip install pyyaml)")

ROOT = Path(__file__).resolve().parent.parent
REG = ROOT / "registry" / "northstar.yaml"
GEN = ROOT / "generated"
BEGIN = "<!-- BEGIN GENERATED (tools/ns.py) — edits inside this block are overwritten -->"
END = "<!-- END GENERATED -->"
ROUTED = {"EXT": "EDGE", "DMZ": "EDGE", "SRV": "INT", "LAN": "INT", "SOC": "INT"}
FW_VM = {"EDGE": "FW-EDGE01", "INT": "FW-INT01"}
VM_FW = {v: k for k, v in FW_VM.items()}
WIN_TEMPLATES = {"server2022", "server2016", "server2008r2", "win11", "win10"}
LINUX_TEMPLATES = {"ubuntu2004", "ubuntu2204srv", "ubuntu2404srv", "ubuntu2204desk", "ubuntu2404desk", "kali"}


# --------------------------------------------------------------------------- model
class Reg:
    def __init__(self, data: dict):
        self.d = data
        self.lab = data["lab"]
        self.host = data["host"]
        self.roles = data["roles"]
        self.nets = OrderedDict((n["zone"], n) for n in data["networks"])
        self.by_bridge = {n["bridge"]: n for n in data["networks"]}
        self.vms = sorted(data["vms"], key=lambda v: v["id"])
        self.by_name = {v["name"]: v for v in self.vms}
        self.templates = data["templates"]
        self.services = data["services"]
        self.flows = data["flows"]
        self.errors: list[str] = []
        self.warnings: list[str] = []

    # -- helpers
    def node_of(self, vm):
        return vm.get("node") or self.host["set_node"][vm["set"]]

    def mac(self, vm, idx):
        vid = vm["id"]
        return f'{self.lab["mac_prefix"]}:{(vid >> 8) & 0xFF:02X}:{vid & 0xFF:02X}:{idx:02X}'

    def zone_of_nic(self, nic):
        return self.by_bridge[nic["bridge"]]["zone"]

    def primary_zone(self, vm):
        return self.zone_of_nic(vm["nics"][0])

    def ip_of(self, vm, zone=None):
        for nic in vm["nics"]:
            if zone and self.zone_of_nic(nic) != zone:
                continue
            if nic["ip"] == "dhcp":
                return vm.get("dhcp_reserved")
            return nic["ip"].split("/")[0]
        return None

    def vms_in_zone(self, zone, include_fw=False):
        out = []
        for vm in self.vms:
            if not include_fw and vm["name"] in VM_FW:
                continue
            if any(self.zone_of_nic(n) == zone for n in vm["nics"]):
                out.append(vm)
        return out

    def runner_os(self, vm):
        t = vm["template"]
        if t in WIN_TEMPLATES:
            return "windows"
        if t in LINUX_TEMPLATES:
            return "linux"
        return None

    def ports(self, service):
        out = []
        for p in self.services[service]:
            if p == "icmp":
                out.append(("icmp", None))
            else:
                proto, port = p.split("/")
                out.append((proto, port))
        return out

    def endpoint(self, ref):
        """Return (kind, zone, name_or_None). kind: zone | vm | self"""
        if ref.endswith(":self"):
            name = ref[:-5]
            return ("self", None, name)
        if ref in self.nets:
            return ("zone", ref, None)
        if ref in self.by_name:
            return ("vm", self.primary_zone(self.by_name[ref]), ref)
        raise KeyError(ref)


def load() -> Reg:
    with open(REG, encoding="utf-8") as fh:
        return Reg(yaml.safe_load(fh))


# --------------------------------------------------------------------------- check
def check(r: Reg) -> bool:
    E, W = r.errors.append, r.warnings.append
    seen_id, seen_name, seen_ip, seen_mac = {}, {}, {}, {}

    # SET-ME scan
    def scan(obj, path=""):
        if isinstance(obj, dict):
            for k, v in obj.items():
                scan(v, f"{path}.{k}" if path else k)
        elif isinstance(obj, list):
            for i, v in enumerate(obj):
                scan(v, f"{path}[{i}]")
        elif isinstance(obj, str) and "SET-ME" in obj:
            W(f"unset value at {path}: {obj}")
    scan(r.d)

    for role, info in r.roles.items():
        if info.get("deputy") == role:
            E(f"role {role} is its own deputy")
        if info.get("deputy") not in r.roles:
            E(f"role {role} deputy {info.get('deputy')} is not a role")

    nets = {}
    for z, n in r.nets.items():
        try:
            nets[z] = ipaddress.ip_network(n["cidr"])
        except ValueError as e:
            E(f"network {z}: {e}")
            continue
        if n["gateway"] and ipaddress.ip_address(n["gateway"]) not in nets[z]:
            E(f"network {z}: gateway outside subnet")
    for a in nets:
        for b in nets:
            if a < b and nets[a].overlaps(nets[b]):
                E(f"networks {a} and {b} overlap")
    if len({n["bridge"] for n in r.nets.values()}) != len(r.nets):
        E("duplicate bridge in networks")

    def claim(table, key, who, what):
        if key in table:
            E(f"duplicate {what} {key}: {table[key]} and {who}")
        table[key] = who

    for vm in r.vms:
        nm = vm["name"]
        claim(seen_id, vm["id"], nm, "VMID")
        claim(seen_name, nm, vm["id"], "hostname")
        for f in ("os", "template", "owner", "set", "cpu", "ram", "disk", "nics", "wazuh", "boot_order"):
            if f not in vm:
                E(f"{nm}: missing field {f}")
        if vm.get("owner") not in r.roles:
            E(f"{nm}: owner {vm.get('owner')} not a role")
        if vm.get("template") not in r.templates:
            E(f"{nm}: unknown template {vm.get('template')}")
        if vm.get("access") not in (None, "red", "blue"):
            E(f"{nm}: access must be red|blue")
        if vm.get("set") not in ("enterprise", "practice"):
            E(f"{nm}: set must be enterprise|practice")
        if len(nm) > 15 and vm.get("template") in WIN_TEMPLATES:
            E(f"{nm}: Windows NetBIOS names must be <= 15 characters")
        for i, nic in enumerate(vm.get("nics", [])):
            claim(seen_mac, r.mac(vm, i), nm, "MAC")
            br = nic["bridge"]
            if br not in r.by_bridge:
                E(f"{nm} net{i}: bridge {br} not in networks")
                continue
            zone = r.by_bridge[br]["zone"]
            if vm["set"] == "practice" and zone != "PRACTICE":
                E(f"{nm}: practice VM attached to {zone} — practice lane must be single-NIC on vmbr70")
            if vm["set"] == "enterprise" and zone == "PRACTICE":
                E(f"{nm}: enterprise VM attached to PRACTICE bridge")
            if zone == "MGMT" and nm not in VM_FW and nm != "MGMT-JUMP01":
                E(f"{nm}: only firewalls and MGMT-JUMP01 may sit on MGMT")
            if nic["ip"] == "dhcp":
                if zone != r.d["dhcp"]["zone"]:
                    E(f"{nm}: DHCP NIC outside the DHCP zone")
                res = vm.get("dhcp_reserved")
                if not res:
                    E(f"{nm}: DHCP NIC without dhcp_reserved address")
                else:
                    ip = ipaddress.ip_address(res)
                    lo, hi = (ipaddress.ip_address(x) for x in r.d["dhcp"]["range"])
                    if not (lo <= ip <= hi):
                        E(f"{nm}: reservation {res} outside DHCP range")
                    claim(seen_ip, res, nm, "IP")
            else:
                iface = ipaddress.ip_interface(nic["ip"])
                if iface.network != nets.get(zone):
                    E(f"{nm} net{i}: {nic['ip']} not in {zone} {r.nets[zone]['cidr']}")
                claim(seen_ip, str(iface.ip), nm, "IP")
                gw = nic.get("gateway", "absent")
                zgw = r.nets[zone]["gateway"]
                if nm not in VM_FW:
                    if gw == "absent":
                        E(f"{nm}: static NIC must state gateway (null if none)")
                    elif gw != zgw:
                        E(f"{nm}: gateway {gw} != zone {zone} gateway {zgw}")
        if vm.get("set") == "practice" and len(vm.get("nics", [])) != 1:
            E(f"{nm}: practice VMs must have exactly one NIC")
        if nm not in VM_FW and len(vm.get("nics", [])) > 1:
            W(f"{nm}: multi-homed non-firewall VM — is that intended?")

    nodes = r.host.get("nodes") or {}
    if not nodes:
        E("host.nodes must list at least one node")
    for st, nd in (r.host.get("set_node") or {}).items():
        if nd not in nodes:
            E(f"host.set_node.{st} = {nd} is not in host.nodes")
    bridge_nodes = defaultdict(set)
    for vm in r.vms:
        if r.node_of(vm) not in nodes:
            E(f"{vm['name']}: node {r.node_of(vm)} is not in host.nodes")
        for nic in vm.get("nics", []):
            bridge_nodes[nic["bridge"]].add(r.node_of(vm))
    if r.host.get("lab_network", "local-bridges") == "local-bridges":
        for br, ns_ in sorted(bridge_nodes.items()):
            if len(ns_) > 1:
                E(f"bridge {br} is used by VMs on several nodes {sorted(ns_)}: local lab bridges have no uplink and cannot span nodes")
    elif r.host.get("lab_network") != "sdn-vxlan":
        E("host.lab_network must be sdn-vxlan or local-bridges")

    corp = [v for v in r.vms if v.get("wazuh") == "corp"]
    win = [v for v in corp if v["template"] in WIN_TEMPLATES]
    lin = [v for v in corp if v["template"] not in WIN_TEMPLATES]
    if (len(corp), len(win), len(lin)) != (14, 9, 5):
        E(f"agent gate expects 14 corporate agents (9 Windows + 5 Linux); registry has {len(corp)} ({len(win)}+{len(lin)})")

    for f in r.flows:
        for side in ("from", "to"):
            try:
                kind, _, name = r.endpoint(f[side])
                if kind == "self" and name not in VM_FW:
                    E(f"flow {f['id']}: {f[side]} — only firewalls have :self")
            except KeyError:
                E(f"flow {f['id']}: unknown endpoint {f[side]}")
        if f["service"] not in r.services:
            E(f"flow {f['id']}: unknown service {f['service']}")
        if f["state"] not in ("baseline", "gated"):
            E(f"flow {f['id']}: state must be baseline|gated")
        for side in ("from", "to"):
            try:
                kind, zone, _ = r.endpoint(f[side])
            except KeyError:
                continue
            if zone == "PRACTICE":
                E(f"flow {f['id']}: nothing may route to or from PRACTICE")
    flow_ids = {f["id"] for f in r.flows}
    for s in r.d.get("scenarios", []):
        for need in s.get("needs_flows", []):
            if not need.startswith("DEC-") and need not in flow_ids:
                E(f"scenario {s['id']}: needs unknown flow {need}")
        if s["target"] not in r.by_name:
            E(f"scenario {s['id']}: unknown target {s['target']}")
    for f in sorted(flow_ids):
        if sum(1 for x in r.flows if x["id"] == f) > 1:
            E(f"duplicate flow id {f}")
    return not r.errors


# --------------------------------------------------------------------------- policy logic
def path_rules(r: Reg, flow):
    """Yield (firewall, interface_zone, src_desc, dst_desc) where a pass rule is needed."""
    sk, sz, sn = r.endpoint(flow["from"])
    dk, dz, dn = r.endpoint(flow["to"])
    src_desc = sn if sk == "vm" else (f"{sn} (self)" if sk == "self" else f"{sz} net")
    if dk == "self":
        fw = VM_FW[dn]
        izone = "TRANSIT" if sk == "self" else sz
        return [(fw, izone, src_desc, f"{dn} interface address on {izone}")]
    dst_desc = dn if dk == "vm" else f"{dz} net"
    if sk == "self":
        sfw = VM_FW[sn]
        dfw = ROUTED[dz]
        if sfw == dfw:
            return []  # firewall-originated traffic out its own interface: no inbound rule
        return [(dfw, "TRANSIT", f"{sn} transit address", dst_desc)]
    if sz not in ROUTED or dz not in ROUTED:
        return [("NONE", sz, src_desc, dst_desc)]
    sfw, dfw = ROUTED[sz], ROUTED[dz]
    if sfw == dfw:
        return [(sfw, sz, src_desc, dst_desc)]
    return [(sfw, sz, src_desc, dst_desc), (dfw, "TRANSIT", src_desc, dst_desc)]


def matches(r: Reg, ref, vm_name, zone):
    kind, z, name = r.endpoint(ref)
    if kind == "zone":
        return z == zone
    if kind == "vm":
        return name == vm_name
    return False


def port_in(port, spec):
    if spec is None:
        return False
    if "-" in spec:
        lo, hi = spec.split("-")
        return int(lo) <= int(port) <= int(hi)
    return int(port) == int(spec)


def allowed(r: Reg, src_vm, src_zone, dst_vm, dst_zone, proto, port, include_gated=False):
    for f in r.flows:
        if f["state"] != "baseline" and not include_gated:
            continue
        try:
            if not matches(r, f["from"], src_vm, src_zone):
                continue
            if not matches(r, f["to"], dst_vm, dst_zone):
                continue
        except KeyError:
            continue
        for p, sp in r.ports(f["service"]):
            if p == proto and port_in(port, sp):
                return f["id"]
    return None


# --------------------------------------------------------------------------- generators
def w(path: Path, text: str, mode=0o644):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")
    path.chmod(mode)


HEADER = "GENERATED by tools/ns.py from registry/northstar.yaml — do not edit; change the registry and regenerate."


def gen_interfaces(r: Reg):
    def stanza(name, comment):
        return (f"auto {name}\niface {name} inet manual\n\tbridge-ports none\n\tbridge-stp off\n\tbridge-fd 0\n"
                f"\tpost-up sysctl -q -w net.ipv6.conf.{name}.disable_ipv6=1\n#{comment}\n\n")
    out = [f"# {HEADER}\n# ONLY for host.lab_network = local-bridges. With sdn-vxlan use generated/proxmox/sdn-plan.md instead.\n# Append to /etc/network/interfaces on the Proxmox node, then: ifreload -a\n"
           "# No bridge-ports (no physical uplink), no address, IPv6 disabled so the HOST\n"
           "# has no link-local address that lab VMs could reach. Verify: proxmox/host-isolation-check.sh\n\n"]
    for z, n in r.nets.items():
        out.append(stanza(n["bridge"], f"NORTHSTAR {z} {n['cidr']}"))
    w(GEN / "proxmox" / "interfaces.northstar", "".join(out))
    off = r.host["restore_bridge_offset"]
    out = [f"# {HEADER}\n# OPTIONAL: isolated bridges for restore tests (restore-set.sh maps vmbrNN -> vmbr{off}+NN).\n"
           "# Nothing routes between these and the live lab. Append, then ifreload -a.\n\n"]
    for z, n in r.nets.items():
        num = int(n["bridge"][4:])
        out.append(stanza(f"vmbr{off + num}", f"NORTHSTAR RESTORE-TEST {z}"))
    w(GEN / "proxmox" / "restore-bridges.northstar", "".join(out))


def gen_sets(r: Reg):
    ent = [v for v in r.vms if v["set"] == "enterprise"]
    prac = [v for v in r.vms if v["set"] == "practice"]
    ad_set = [v for v in r.vms if v["name"] == "FW-INT01" or r.primary_zone(v) in ("SRV", "LAN")]
    lines = [f"# {HEADER}", "# Sourced by scripts in proxmox/. Plain shell, no YAML needed on the host."]
    def q(k, v):
        lines.append(f'{k}="{v}"')
    q("NS_CLUSTER", r.host.get("cluster", ""))
    q("NS_NODES", " ".join(r.host["nodes"]))
    q("NS_MGMT_IPS", " ".join(r.host["nodes"].values()))
    q("NS_NODE_OF", " ".join(f'{v["id"]}={r.node_of(v)}' for v in r.vms))
    q("NS_LAB_NETWORK", r.host.get("lab_network", "local-bridges"))
    q("NS_VM_STORAGE", r.host["vm_storage"])
    q("NS_BACKUP_STORAGE", r.host["backup_storage"])
    q("NS_RESTORE_BRIDGE_OFFSET", r.host["restore_bridge_offset"])
    q("NS_RESTORE_VMID_OFFSET", r.host["restore_vmid_offset"])
    q("NS_ENTERPRISE_IDS", " ".join(str(v["id"]) for v in ent))
    q("NS_PRACTICE_IDS", " ".join(str(v["id"]) for v in prac))
    q("NS_AD_SET_IDS", " ".join(str(v["id"]) for v in ad_set))
    q("NS_ALL_IDS", " ".join(str(v["id"]) for v in r.vms))
    q("NS_RED_IDS", " ".join(str(v["id"]) for v in r.vms if v.get("access") == "red"))
    q("NS_BLUE_IDS", " ".join(str(v["id"]) for v in r.vms if v.get("access") == "blue"))
    # mid-cohort reset: the exercise range only — keep SOC (first-half evidence) and MGMT untouched
    q("NS_RESET_IDS", " ".join(str(v["id"]) for v in ent if r.primary_zone(v) not in ("SOC", "MGMT")))
    q("NS_LAB_BRIDGES", " ".join(n["bridge"] for n in r.nets.values()))
    q("NS_PRACTICE_BRIDGES", " ".join(n["bridge"] for n in r.nets.values() if n["zone"] == "PRACTICE"))
    q("NS_ENTERPRISE_BRIDGES", " ".join(n["bridge"] for n in r.nets.values() if n["zone"] != "PRACTICE"))
    q("NS_BOOT_ORDER", " ".join(f'{v["id"]}:{v["boot_order"]}' for v in r.vms))
    q("NS_NAMES", " ".join(f'{v["id"]}={v["name"]}' for v in r.vms))
    q("NS_NICS", " ".join(f'{v["id"]}/{i}/{n["bridge"]}/{r.mac(v, i)}' for v in r.vms for i, n in enumerate(v["nics"])))
    w(GEN / "proxmox" / "sets.env", "\n".join(lines) + "\n")


def gen_create(r: Reg):
    st, iso = r.host["vm_storage"], r.host["iso_storage"]
    L = [
        "#!/usr/bin/env bash",
        f"# {HEADER}",
        "# Creates EMPTY VM shells exactly as registered (IDs, MACs, bridges, firmware, disks).",
        "# Safe by default: prints commands only. Use --apply to execute.",
        "#   ./create-vms.sh                 # dry run, all VMs",
        "#   ./create-vms.sh --apply 200 201 # create only these",
        "# Existing VMIDs are never touched. Every VM is created with onboot=0 and protection=1.",
        "set -euo pipefail",
        'APPLY=0; if [[ "${1:-}" == "--apply" ]]; then APPLY=1; shift; fi',
        'WANT=" $* "',
        'want() { [[ "$WANT" == "  " || "$WANT" == *" $1 "* ]]; }',
        "fail() { echo \"ERROR: $*\" >&2; exit 1; }",
        "if (( APPLY )); then",
        "  command -v qm >/dev/null || fail 'run this on the Proxmox node'",
        f'  case "$(hostname)" in {"|".join(r.host["nodes"])}) ;; *) fail "this is $(hostname), not a lab node ({" ".join(r.host["nodes"])})";; esac',
        f'  for b in {" ".join(n["bridge"] for n in r.nets.values())}; do ip link show "$b" >/dev/null 2>&1 || fail "bridge $b missing (apply interfaces.northstar first)"; done',
        "  for p in northstar-enterprise northstar-practice; do pveum pool list 2>/dev/null | grep -qw \"$p\" || fail \"pool $p missing (run proxmox/setup-access.sh first)\"; done",
        "fi",
        "mk() {",
        '  local id=$1 node=$2; shift 2',
        '  want "$id" || return 0',
        '  if (( APPLY )) && [[ "$(hostname)" != "$node" ]]; then echo "SKIP $id: belongs on node $node (run there)"; return 0; fi',
        '  if (( APPLY )); then',
        '    if qm status "$id" >/dev/null 2>&1; then echo "SKIP $id: already exists"; return 0; fi',
        '    qm create "$id" "$@" && echo "CREATED $id"',
        "  else",
        "    printf 'qm create %q' \"$id\"; printf ' %q' \"$@\"; echo",
        "  fi",
        "}",
        "",
    ]
    for vm in r.vms:
        t = r.templates[vm["template"]]
        a = [f"--name {vm['name']}", f"--ostype {t['ostype']}", f"--machine {t['machine']}", f"--bios {t['bios']}",
             f"--sockets 1 --cores {vm['cpu']}", "--cpu " + ("kvm64" if vm["template"] == "imported" else "host"),
             f"--memory {vm['ram'] * 1024}", f"--pool northstar-{vm['set']}",
             "--onboot 0 --protection 1", f"--startup order={vm['boot_order']}",
             f"--tags 'northstar;set-{vm['set']};zone-{r.primary_zone(vm).lower()};owner-{vm['owner'].lower()}'",
             f"--description 'Northstar {vm['name']} | owner {vm['owner']} | doc systems/{vm['name']}.md | registry v{r.d['meta']['registry_version']}'"]
        if t.get("agent"):
            a.append("--agent enabled=1")
        if vm["template"] in WIN_TEMPLATES:
            a.append("--vmgenid 1")
        bus = t["disk_bus"]
        if t.get("import"):
            boot = f"{bus}0"  # disk is imported after creation
        elif bus == "scsi":
            a.append("--scsihw virtio-scsi-single")
            a.append(f"--scsi0 {st}:{vm['disk']},discard=on,iothread=1,ssd=1")
            boot = "scsi0;ide2"
        else:
            a.append(f"--{bus}0 {st}:{vm['disk']},discard=on,ssd=1")
            boot = f"{bus}0;ide2"
        if t.get("efi"):
            a.append(f"--efidisk0 {st}:1,efitype=4m,pre-enrolled-keys=1")
        if t.get("tpm"):
            a.append(f"--tpmstate0 {st}:1,version=v2.0")
        for i, nic in enumerate(vm["nics"]):
            a.append(f"--net{i} {t['nic_model']}={r.mac(vm, i)},bridge={nic['bridge']},firewall=0")
        if t.get("iso"):
            src = "none" if "SET-ME" in t["iso"] else f"{iso}:iso/{t['iso']}"
            a.append(f"--ide2 {src},media=cdrom")
        if t.get("extra_iso"):
            a.append(f"--ide0 {iso}:iso/{t['extra_iso']},media=cdrom")
        a.append(f"--boot 'order={boot}'")
        L.append(f"# {vm['id']} {vm['name']} — {vm['os']} — owner {vm['owner']}")
        if t.get("import"):
            L.append(f"#   After create: qm disk import {vm['id']} <Metasploitable.vmdk> {st}")
            L.append(f"#                 qm set {vm['id']} --ide0 {st}:vm-{vm['id']}-disk-0 ; then set static IP inside the guest")
        L.append(f"mk {vm['id']} {r.node_of(vm)} " + " \\\n   ".join(a))
        L.append("")
    w(GEN / "proxmox" / "create-vms.sh", "\n".join(L) + "\n", 0o755)


def gen_clone(r: Reg):
    st = r.host["vm_storage"]
    L = ["#!/usr/bin/env bash", f"# {HEADER}",
         "# Full-clone VMs from prepared templates, then force every registry setting",
         "# (MACs, bridges, resources, tags, protection). Dry run unless --apply.",
         "#   ./clone-vms.sh --apply 210 211 212",
         "# Templates must be generalised first (runbooks/05 Windows sysprep, runbooks/06 Linux machine-id).",
         "set -euo pipefail",
         'APPLY=0; if [[ "${1:-}" == "--apply" ]]; then APPLY=1; shift; fi',
         '[[ $# -gt 0 ]] || { echo "name the VMIDs to clone" >&2; exit 2; }',
         'WANT=" $* "', 'want() { [[ "$WANT" == *" $1 "* ]]; }',
         "x() { if (( APPLY )); then \"$@\"; else printf 'DRY-RUN:'; printf ' %q' \"$@\"; echo; fi; }",
         ""]
    for vm in r.vms:
        t = r.templates[vm["template"]]
        if "template_vmid" not in t:
            continue
        tid, vid = t["template_vmid"], vm["id"]
        L.append(f"if want {vid}; then  # {vm['name']} from template {tid} ({vm['template']})")
        L.append(f"  if (( APPLY )) && qm status {vid} >/dev/null 2>&1; then echo 'SKIP {vid}: exists'; else")
        L.append(f"  x qm clone {tid} {vid} --full 1 --name {vm['name']} --pool northstar-{vm['set']} --storage {st}")
        sets = [f"--cores {vm['cpu']}", f"--memory {vm['ram'] * 1024}", "--onboot 0", "--protection 1",
                f"--startup order={vm['boot_order']}",
                f"--tags 'northstar;set-{vm['set']};zone-{r.primary_zone(vm).lower()};owner-{vm['owner'].lower()}'",
                f"--description 'Northstar {vm['name']} | owner {vm['owner']} | doc systems/{vm['name']}.md | registry v{r.d['meta']['registry_version']}'"]
        if vm["template"] in WIN_TEMPLATES:
            sets.append("--vmgenid 1")
        for i, nic in enumerate(vm["nics"]):
            sets.append(f"--net{i} {t['nic_model']}={r.mac(vm, i)},bridge={nic['bridge']},firewall=0")
        L.append(f"  x qm set {vid} " + " ".join(sets))
        L.append(f"  x qm disk resize {vid} {t['disk_bus']}0 {vm['disk']}G || echo 'resize skipped (template disk already >= target)'")
        L.append("  fi")
        L.append("fi")
    w(GEN / "proxmox" / "clone-vms.sh", "\n".join(L) + "\n", 0o755)


OSTYPE_GUI = {"l26": "Linux — 6.x - 2.6 Kernel", "win11": "Microsoft Windows — 11/2022/2025",
              "win10": "Microsoft Windows — 10/2016/2019", "w2k8": "Microsoft Windows — 7/2008r2", "other": "Other"}
NIC_GUI = {"virtio": "VirtIO (paravirtualized)", "e1000": "Intel E1000"}
BUS_GUI = {"scsi": "SCSI", "sata": "SATA", "ide": "IDE"}


def gen_buildsheets(r: Reg):
    st, iso = r.host["vm_storage"], r.host["iso_storage"]
    for role in sorted({v["owner"] for v in r.vms}):
        mine = [v for v in r.vms if v["owner"] == role]
        out = [f"# Build sheets — {role} ({r.roles[role]['title']})\n", f"> {HEADER}\n",
               "Type these values into **Create VM** exactly. Anything not listed: leave the default.",
               "If a value looks wrong, **stop and raise it**: the registry gets fixed first, then this sheet is regenerated.",
               "Untick **Start after created** on the last page. Record what you did in `systems/<HOST>.md`.\n",
               "| VMID | Host | OS | Bridge(s) | Address | vCPU | RAM | Disk |", "|---|---|---|---|---|---|---|---|"]
        for v in mine:
            addr = ", ".join((f"DHCP→{v.get('dhcp_reserved')}" if n["ip"] == "dhcp" else n["ip"]) for n in v["nics"])
            out.append(f"| {v['id']} | {v['name']} | {v['os']} | {', '.join(n['bridge'] for n in v['nics'])} | {addr} | {v['cpu']} | {v['ram']} GB | {v['disk']} GB |")
        for v in mine:
            t = r.templates[v["template"]]
            bus = t["disk_bus"]
            win = v["template"] in WIN_TEMPLATES
            rows = [
                ("General", "Node", f"**{r.node_of(v)}**" + (" (suggested; VXLAN lets it run on either node)" if r.host.get("lab_network") == "sdn-vxlan" else "")), ("General", "VM ID", v["id"]), ("General", "Name", v["name"]),
                ("General", "Resource Pool", f"northstar-{v['set']}"),
                ("OS", "ISO image", "none — disk is imported (see note)" if t.get("import") else f"{iso}: {t.get('iso')}"),
                ("OS", "Guest OS type / version", OSTYPE_GUI.get(t["ostype"], t["ostype"])),
            ]
            if win and t.get("extra_iso"):
                rows.append(("OS", "Add additional drive for VirtIO drivers", f"✓ {iso}: {t['extra_iso']}"))
            rows += [
                ("System", "Machine", "q35" if t["machine"] == "q35" else "Default (i440fx)"),
                ("System", "BIOS", "OVMF (UEFI)" if t["bios"] == "ovmf" else "Default (SeaBIOS)"),
            ]
            if t.get("efi"):
                rows += [("System", "Add EFI Disk", f"✓ storage {st}, Pre-Enroll keys ✓")]
            if t.get("tpm"):
                rows += [("System", "Add TPM", f"✓ storage {st}, version v2.0")]
            if bus == "scsi":
                rows.append(("System", "SCSI Controller", "VirtIO SCSI single"))
            rows.append(("System", "Qemu Agent", "✓" if t.get("agent") else "☐ (leave off)"))
            if t.get("import"):
                rows.append(("Disks", "Disk", "delete the default disk — imported later"))
            else:
                extra = "Discard ✓, SSD emulation ✓" + (", IO thread ✓" if bus == "scsi" else "")
                rows.append(("Disks", "Bus/Device · Storage · Size", f"{BUS_GUI[bus]} 0 · {st} · {v['disk']} GiB · {extra}"))
            rows += [("CPU", "Sockets / Cores / Type", f"1 / {v['cpu']} / {'kvm64' if t.get('import') else 'host'}"),
                     ("Memory", "Memory (MiB)", v["ram"] * 1024)]
            for i, n in enumerate(v["nics"]):
                where = "Network" if i == 0 else f"after creation: Hardware → Add → Network Device (net{i})"
                rows.append((where, f"net{i} Bridge · Model · MAC · Firewall",
                             f"**{n['bridge']}** · {NIC_GUI[t['nic_model']]} · `{r.mac(v, i)}` · ☐ off"))
            rows += [("Confirm", "Start after created", "☐ **unticked**"),
                     ("After: Options", "Start at boot", "No"), ("After: Options", "Protection", "Yes"),
                     ("After: Options", "Start/Shutdown order", f"order={v['boot_order']}"),
                     ("After: Summary", "Tags", f"northstar, set-{v['set']}, zone-{r.primary_zone(v).lower()}, owner-{v['owner'].lower()}"),
                     ("After: Summary", "Notes", f"owner {v['owner']} · doc systems/{v['name']}.md")]
            if win:
                rows.append(("After: Options", "VM Generation ID", "leave the auto-generated value (don't clear it)"))
            out.append(f"\n## {v['id']} {v['name']} — {v['os']}\n")
            if v.get("review"):
                out.append(f"> Note: {v['review']}\n")
            if t.get("note"):
                out.append(f"> Template note: {t['note']}\n")
            out.append("| Wizard tab | Field | Value |\n|---|---|---|")
            out += [f"| {a} | {b} | {c} |" for a, b, c in rows]
            gw = [n.get("gateway") for n in v["nics"] if n["ip"] != "dhcp"]
            out.append(f"\nIn-guest: hostname `{v['name']}`; " + (
                "address by DHCP reservation (MAC above)." if v["nics"][0]["ip"] == "dhcp" else
                f"static {', '.join(n['ip'] for n in v['nics'])}, gateway {gw[0] if gw and gw[0] else 'none'}.") +
                       (" Firewall: follow `generated/network/opnsense-plan.md`." if v["name"] in VM_FW else ""))
        w(GEN / "buildsheets" / f"{role}.md", "\n".join(out) + "\n")



def gen_topology(r: Reg):
    """Mermaid topology (GitHub renders it). Regenerated with everything else."""
    def nid(name):
        return name.replace("-", "_")
    targets = defaultdict(list)
    for sc in r.d.get("scenarios", []):
        targets[sc["target"]].append(sc["id"])
    L = ["flowchart LR"]
    for nd, ip in r.host["nodes"].items():
        sets = [k for k, v in r.host["set_node"].items() if v == nd]
        L.append(f'  subgraph N_{nd}["Node {nd} · {ip} · {" + ".join(sets)}"]')
        L.append("    direction LR")
        for z, n in r.nets.items():
            if z == "TRANSIT":
                continue
            members = [v for v in r.vms if v["name"] not in VM_FW and r.node_of(v) == nd
                       and any(r.zone_of_nic(x) == z for x in v["nics"])]
            if not members:
                continue
            gw = f" · gw {n['gateway']}" if n["gateway"] else " · no gateway"
            L.append(f'    subgraph Z_{z}["{z} · {n["bridge"]} · {n["cidr"]}{gw}"]')
            for v in members:
                ip_ = r.ip_of(v, z) or "?"
                suffix = "." + ip_.split(".")[-1]
                if v["nics"][0]["ip"] == "dhcp":
                    suffix += " DHCP"
                tag = f"<br/><b>{', '.join(targets[v['name']])}</b>" if v["name"] in targets else ""
                if v.get("foothold"):
                    tag += "<br/><b>phished foothold</b>"
                L.append(f'      {nid(v["name"])}["{v["name"]}<br/>{suffix} · {v["os"].split("(")[0].split(",")[0].strip()}{tag}"]')
            L.append("    end")
        for fw in ("FW-EDGE01", "FW-INT01"):
            if fw in r.by_name and r.node_of(r.by_name[fw]) == nd:
                L.append(f'    {nid(fw)}{{{{"{fw}<br/>OPNsense"}}}}')
        L.append("  end")
    # wiring
    ent = r.host["set_node"]["enterprise"]
    if all(fw in r.by_name for fw in ("FW-EDGE01", "FW-INT01")):
        for z in ("EXT", "DMZ"):
            L.append(f"  Z_{z} --- FW_EDGE01")
        L.append(f'  FW_EDGE01 ---|"TRANSIT {r.nets["TRANSIT"]["cidr"]}"| FW_INT01')
        for z in ("SRV", "LAN", "SOC"):
            L.append(f"  FW_INT01 --- Z_{z}")
        L.append('  Z_MGMT -.-|"GUI only"| FW_EDGE01')
        L.append('  Z_MGMT -.-|"GUI only"| FW_INT01')
    L += ["  classDef fw fill:#f4a261,stroke:#9c4a12,color:#000",
          "  classDef red fill:#e76f51,stroke:#7a1f0b,color:#fff",
          "  classDef blue fill:#457b9d,stroke:#1d3557,color:#fff",
          "  classDef base fill:#e9f5db,stroke:#4f772d,color:#000",
          "  class FW_EDGE01,FW_INT01 fw"]
    reds = [nid(v["name"]) for v in r.vms if v.get("access") == "red"]
    blues = [nid(v["name"]) for v in r.vms if v.get("access") == "blue" or v["name"] in ("SOC-SIEM01", "PRAC-SIEM01")]
    bases = [nid(v["name"]) for v in r.vms if v.get("baseline")]
    for cls, ids in (("red", reds), ("blue", blues), ("base", bases)):
        if ids:
            L.append(f"  class {','.join(ids)} {cls}")
    doc = [f"# Topology\n", f"> {HEADER}\n",
           "Physical placement, networks, firewalls and every VM. **Red** = attacker boxes, **blue** = SOC/Blue team,",
           "**green** = comparison baselines (never weakened), **bold ATK-xx** = scenario targets. Dotted = management only.",
           "PRACTICE has no gateway and no link to anything: it is isolated by having no router at all.",
           "Allowed traffic between zones: `flow-matrix.md` (everything else is denied and logged).\n",
           "```mermaid", *L, "```", ""]
    w(GEN / "network" / "topology.md", "\n".join(doc))


def gen_sdn(r: Reg):
    if r.host.get("lab_network") != "sdn-vxlan":
        return
    peers = ",".join(r.host["nodes"].values())
    out = [f"# SDN VXLAN plan\n", f"> {HEADER}\n",
           "Lab networks are Proxmox SDN VNets in one VXLAN zone spanning both nodes (DEC-028). Build in",
           "Datacenter → SDN, then **Apply**. VNet IDs must match the `bridge:` names in the registry: every build sheet,",
           "DHCP reservation and check uses them. If you already used other names, tell E0: the registry changes (one",
           "line per network), not the VMs.\n",
           "## Zone\n", "| Field | Value |", "|---|---|",
           "| Type | VXLAN |", "| ID | `nslab` |", f"| Peers | `{peers}` |",
           "| MTU | **1450** if the cluster network is 1500 (VXLAN adds 50 bytes). If the physical network allows ≥ 1550, set 1500 instead and guests need no change |",
           "| Nodes | all |\n",
           "## VNets (no subnets, no gateway: the OPNsense VMs route, Proxmox must not)\n",
           "| VNet ID | Alias | Tag (VNI) | Zone purpose |", "|---|---|---|---|"]
    for z, n in r.nets.items():
        num = int(n["bridge"].replace("vmbr", "") or 0)
        out.append(f"| `{n['bridge']}` | {z} | {10000 + num} | {n['purpose']} |")
    out += ["\n## MTU: the one VXLAN gotcha",
            "With zone MTU 1450, a guest still using 1500 drops large packets: logons, SMB copies and HTTPS stall",
            "while ping works. Pick one fix and record it in DECISIONS.md:",
            "1. **Underlay ≥ 1550 bytes** → zone MTU 1500 → nothing to change in guests (best, needs the physical switch/NICs).",
            "2. **Zone 1450** → VirtIO NICs: set `mtu=1` on each NIC (Hardware → Network Device → MTU = 1, i.e. inherit from the VNet).",
            "   Intel E1000 NICs (Metasploitable2, a 2008 R2 legacy server) can't do that: set 1450 inside the guest.",
            "   OPNsense: set MTU 1450 on every interface.",
            "\nTest from any Linux VM to its gateway: `ping -M do -s 1422 <gw>` must succeed at zone MTU 1450",
            "(or `-s 1472` at 1500), and one size larger must fail cleanly, not time out.\n",
            "## Rules that still apply",
            "- No VNet gets a subnet/gateway in SDN (that would make the *host* a router into the lab).",
            "- Set `LISTEN_IP` for pveproxy on each node (runbooks/03): SDN bridges get IPv6 link-local addresses,",
            "  and binding the UI to the management IP is what keeps the lab off the Proxmox UI.",
            "- Every VM keeps its registry MAC address."]
    w(GEN / "proxmox" / "sdn-plan.md", "\n".join(out) + "\n")


def agent_groups(r: Reg, vm):
    t = vm["template"]
    z = r.primary_zone(vm)
    if t in WIN_TEMPLATES:
        g = ["windows-servers" if z == "SRV" else "windows-workstations"]
    else:
        g = ["linux-desktops" if "desk" in t else "linux-servers"]
    if z == "DMZ":
        g.append("dmz")
    for sc in r.d.get("scenarios", []):
        if sc["target"] == vm["name"]:
            g.append(sc["id"].lower().replace("-", ""))
    return g


def gen_agents(r: Reg):
    mgr = r.ip_of(r.by_name["SOC-SIEM01"])
    corp = [v for v in r.vms if v.get("wazuh") == "corp"]
    out = [f"# Wazuh agent plan (enterprise)\n", f"> {HEADER}\n",
           f"Manager **SOC-SIEM01 {mgr}**, Wazuh {r.lab['wazuh_version']}, ports {', '.join(map(str, r.lab['wazuh_ports']))}/tcp (flows F09–F11).",
           "Create the groups on the manager first (`telemetry/agent-groups/`), then install. The enrolment password comes from the",
           "vault Doc row *Wazuh enrolment password*: the scripts prompt for it; never put it on a command line in docs.\n",
           f"Gate: **{len(corp)} agents active** ({sum(v['template'] in WIN_TEMPLATES for v in corp)} Windows + "
           f"{sum(v['template'] not in WIN_TEMPLATES for v in corp)} Linux).\n",
           "| Host | OS | Groups | Install (from the ns-tools ISO) |", "|---|---|---|---|"]
    buf = io.StringIO(); cw = csv.writer(buf, lineterminator="\n")
    cw.writerow(["host", "os", "groups", "manager"])
    for v in corp:
        g = ",".join(agent_groups(r, v))
        if v["template"] in WIN_TEMPLATES:
            cmd = f"`.\\Install-WazuhAgent.ps1 -Groups {g}`"
        else:
            cmd = f"`sudo ./install-wazuh-agent.sh {g}`"
        out.append(f"| {v['name']} | {v['os'].split('(')[0].strip()} | `{g}` | {cmd} |")
        cw.writerow([v["name"], v["os"], g, mgr])
    w(GEN / "telemetry" / "agent-plan.md", "\n".join(out) + "\n")
    w(GEN / "telemetry" / "agent-plan.csv", buf.getvalue())

def gen_dhcp(r: Reg):
    buf = io.StringIO()
    cw = csv.writer(buf, lineterminator="\n")
    cw.writerow(["hostname", "mac", "ipaddr", "description"])
    for vm in r.vms:
        if vm.get("dhcp_reserved"):
            cw.writerow([vm["name"], r.mac(vm, 0), vm["dhcp_reserved"], f"Northstar {vm['name']} (owner {vm['owner']})"])
    w(GEN / "network" / "dhcp-reservations.csv", buf.getvalue())


def gen_opnsense(r: Reg):
    out = [f"# OPNsense build plan\n\n> {HEADER}\n",
           "Rules are listed on the interface where traffic ENTERS the firewall (OPNsense default).",
           "Every interface ends with an explicit `block log any any` for IPv4 **and** IPv6.\n",
           "## Global settings checklist (both firewalls)\n",
           "- [ ] Interfaces → WAN: **uncheck** *Block private networks* and *Block bogon networks* (every lab address is RFC1918 — leaving these on silently drops all transit traffic).",
           "- [ ] Firewall → NAT → Outbound: mode **Disabled** (no inter-zone NAT). Confirm no automatic rules remain.",
           "- [ ] System → Gateways: no default gateway; no upstream DNS; System → Settings → General: *no* DNS servers.",
           "- [ ] Every interface: IPv6 Configuration Type = **None**. Add `block log inet6 any` as the last rule anyway.",
           "- [ ] System → Settings → Administration: *Listen Interfaces* = **MGMT only**; HTTPS; SSH (if enabled) on MGMT only; anti-lockout stays on MGMT (it is the OPNsense `LAN`).",
           "- [ ] Firewall → Settings → Advanced: Default block action = **Drop** (flow tests read 'timeout' as blocked).",
           "- [ ] System → Settings → Logging → Remote: send firewall + system logs to 10.10.50.10 udp/514.",
           f"- [ ] Both firewalls on the **same pinned OPNsense release**; disable automatic update checks (no Internet).",
           "- [ ] Export config.xml after every change → encrypted backup store (NOT git — it contains password hashes and private keys).\n"]
    for fwname in ("FW-EDGE01", "FW-INT01"):
        fw = VM_FW[fwname]
        vm = r.by_name[fwname]
        out.append(f"## {fwname}\n\n| OPNsense interface | Bridge | MAC | Address |\n|---|---|---|---|")
        for i, nic in enumerate(vm["nics"]):
            out.append(f"| {nic.get('opn_if', '')} | {nic['bridge']} | `{r.mac(vm, i)}` | {nic['ip']} |")
        out.append("\n**Static routes**\n")
        if fw == "EDGE":
            for z in ("SRV", "LAN", "SOC"):
                out.append(f"- {r.nets[z]['cidr']} via 10.10.99.2 (gateway object `GW_INT`)")
        else:
            for z in ("EXT", "DMZ"):
                out.append(f"- {r.nets[z]['cidr']} via 10.10.99.1 (gateway object `GW_EDGE`)")
        out.append("- **No default route.** MGMT (10.10.60.0/24) and PRACTICE (10.10.70.0/24) are never routed.\n")
        if fw == "EDGE":
            out.append("**Services**: Unbound DNS on EXT + DMZ only, acting as the fake-Internet DNS (host overrides e.g. `www.northstar-industries.example` → 10.10.20.10). NTP server on EXT + DMZ, syncing from FW-INT01 over TRANSIT (flow F26).\n")
        else:
            out.append("**Services**: NTP server on SRV/LAN/SOC (local clock / orphan mode — the lab's single time authority). "
                       f"Dnsmasq DHCP on CORP_LAN only: range {r.d['dhcp']['range'][0]}–{r.d['dhcp']['range'][1]}, "
                       f"DNS option {r.d['dhcp']['dns_before_ad']} before AD → {r.d['dhcp']['dns_after_ad']} after AD, domain `{r.lab['domain']}`, "
                       "reservations from `generated/network/dhcp-reservations.csv`.\n")
        rules = defaultdict(list)
        for f in r.flows:
            for (fwx, iz, s, d) in path_rules(r, f):
                if fwx == fw:
                    ports = ", ".join(r.services[f["service"]])
                    rules[iz].append((f["id"], f["state"], s, d, ports, f["why"]))
        for iz in sorted(rules, key=lambda z: list(r.nets).index(z)):
            out.append(f"**Interface {iz}** (inbound)\n\n| Flow | State | Source | Destination | Ports | Why |\n|---|---|---|---|---|---|")
            for fid, stt, s, d, p, why in rules[iz]:
                flag = "ON" if stt == "baseline" else "**OFF — gated**"
                out.append(f"| {fid} | {flag} | {s} | {d} | {p} | {why} |")
            out.append(f"| — | ON | any | any | any | `block log` IPv4+IPv6 (last rule) |\n")
        out.append("Interfaces not listed above get only the final `block log` rule.\n")
    out.append("## Gated flows\n\nGated rules are created **disabled but with logging on**, named with their flow ID (e.g. `G01 MC01->EXT callback`). "
               "Enable only when an approved scenario manifest names the ID; record the change; disable at reset. "
               "The flow test then expects ALLOW for that row — rerun it.\n")
    w(GEN / "network" / "opnsense-plan.md", "\n".join(out))


def gen_flow_matrix(r: Reg):
    out = [f"# Flow matrix\n\n> {HEADER}\n", "Anything not listed is **denied and logged** (IPv4 and IPv6).\n",
           "| ID | State | From | To | Service | Ports | Enforced on | Why |", "|---|---|---|---|---|---|---|---|"]
    for f in r.flows:
        enf = "; ".join(f"{fw}/{iz}" for fw, iz, *_ in path_rules(r, f)) or "(originates on firewall)"
        out.append(f"| {f['id']} | {f['state']} | {f['from']} | {f['to']} | {f['service']} | {', '.join(r.services[f['service']])} | {enf} | {f['why']} |")
    out.append("\n## Scenario dependencies\n\n| Scenario | Target | Tier | Needs | Proof |\n|---|---|---|---|---|")
    for s in r.d.get("scenarios", []):
        out.append(f"| {s['id']} | {s['target']} | {s['tier']} | {', '.join(s['needs_flows'])} | {s['proof']} |")
    w(GEN / "network" / "flow-matrix.md", "\n".join(out) + "\n")


def gen_tests(r: Reg):
    rows = []
    n = 0
    runners = [v for v in r.vms if v.get("test_runner")]

    def add(src, dst_name, dst_ip, proto, port, expect, flow, note=""):
        nonlocal n
        n += 1
        rows.append([f"T{n:04d}", src["name"], r.runner_os(src), dst_name, dst_ip, proto, port, expect, flow, note])

    # 1. every baseline/gated flow, from every runner that can originate it
    for f in r.flows:
        sk, sz, sn = r.endpoint(f["from"])
        dk, dz, dn = r.endpoint(f["to"])
        if sk == "self":
            continue  # firewall-originated: verify in SIEM (manual)
        srcs = [v for v in runners if (sk == "vm" and v["name"] == sn) or (sk == "zone" and r.primary_zone(v) == sz)]
        if dk == "self":
            fwvm = r.by_name[dn]
            # address of the firewall on the source's zone
            src_zone = sz
            dst_ip = next(n_["ip"].split("/")[0] for n_ in fwvm["nics"] if r.zone_of_nic(n_) == src_zone)
            dst_name = dn
        elif dk == "vm":
            dst_name, dst_ip = dn, r.ip_of(r.by_name[dn])
        else:
            cand = r.vms_in_zone(dz)
            if f["service"] == "callback":  # callbacks go to attacker boxes
                cand = [v for v in cand if v.get("access") == "red"] or cand
            dst_name, dst_ip = cand[0]["name"], r.ip_of(cand[0], dz)
        for src in srcs:
            for proto, port in r.ports(f["service"]):
                if proto != "tcp":
                    continue
                p = port.split("-")[0]
                expect = "ALLOW" if f["state"] == "baseline" else "DENY"
                note = "" if f["state"] == "baseline" else f"gated: becomes ALLOW only while {f['id']} is enabled"
                add(src, dst_name, dst_ip, "tcp", p, expect, f["id"], note)

    # 2. must-deny probes between zones
    deny_ports = [p.split("/")[1] for p in r.d["deny_probe_ports"]]
    for src in runners:
        sz = r.primary_zone(src)
        for dz in r.nets:
            if dz == "TRANSIT":
                continue
            targets = [v for v in r.vms_in_zone(dz) if v["name"] != src["name"]]
            if not targets:
                continue
            tgt = targets[0]
            for p in deny_ports:
                if dz == sz:
                    continue  # same L2 segment: not firewalled by design
                if allowed(r, src["name"], sz, tgt["name"], dz, "tcp", p):
                    continue
                add(src, tgt["name"], r.ip_of(tgt, dz), "tcp", p, "DENY", "default-deny", f"{sz}->{dz}")
        # firewall GUIs must NOT answer on exercise interfaces
        gw = r.nets[sz]["gateway"]
        if gw:
            fwname = FW_VM[ROUTED[sz]]
            for p in ("443", "22"):
                if not allowed(r, src["name"], sz, fwname, sz, "tcp", p):
                    add(src, f"{fwname} ({sz} addr)", gw, "tcp", p, "DENY", "fw-gui", "firewall GUI must listen on MGMT only")
        for probe in r.d["internet_probes"]:
            ip, pp = probe.split(":")
            add(src, "REAL-INTERNET", ip, "tcp", pp.split("/")[1], "DENY", "no-internet")
        for nd, ip in r.host["nodes"].items():
            for pp in r.d["host_probe_ports"]:
                add(src, f"PROXMOX-{nd.upper()}", ip, "tcp", pp.split("/")[1], "DENY", "no-host-mgmt")

    buf = io.StringIO()
    cw = csv.writer(buf, lineterminator="\n")
    cw.writerow(["test_id", "src_host", "src_os", "dst_host", "dst_ip", "proto", "port", "expect", "flow", "note"])
    cw.writerows(rows)
    w(GEN / "tests" / "expected-flows.csv", buf.getvalue())

    # L2 expectations for the IPv6 neighbour scan
    buf = io.StringIO()
    cw = csv.writer(buf, lineterminator="\n")
    cw.writerow(["bridge", "mac", "host"])
    for vm in r.vms:
        for i, nic in enumerate(vm["nics"]):
            cw.writerow([nic["bridge"], r.mac(vm, i).lower(), vm["name"]])
    w(GEN / "tests" / "expected-l2.csv", buf.getvalue())

    manual = [f"# Manual checks (not automatable by flowtest)\n\n> {HEADER}\n",
              "| Flow | Check | How |", "|---|---|---|"]
    for f in r.flows:
        kinds = {p for p, _ in r.ports(f["service"])}
        sk = r.endpoint(f["from"])[0]
        if sk == "self" or kinds - {"tcp"}:
            how = "Confirm events arrive in Wazuh with correct timestamps" if f["service"] == "syslog" else \
                  "udp: `w32tm /stripchart` / `chronyc sources` / `nslookup`; icmp: `ping`"
            manual.append(f"| {f['id']} | {f['from']} → {f['to']} {', '.join(p for p in r.services[f['service']] if not p.startswith('tcp'))} | {how} |")
    manual.append("| ALL | IPv6: no host or cross-zone neighbour visible | `flowtest.sh ipv6scan` on every Linux runner |")
    manual.append("| ALL | Reboot both firewalls, rerun the full suite | Phase 3 requirement |")
    w(GEN / "tests" / "manual-checks.md", "\n".join(manual) + "\n")
    return len(rows)


def capacity(r: Reg, only_original=False):
    vms = [v for v in r.vms if not (only_original and v.get("review", "").startswith("new"))]
    return len(vms), sum(v["cpu"] for v in vms), sum(v["ram"] for v in vms), sum(v["disk"] for v in vms)


def gen_tables(r: Reg):
    out = [f"# Registry tables\n\n> {HEADER}\n", "## Networks\n",
           "| Zone | Bridge | Subnet | Gateway | Firewall | Purpose |", "|---|---|---|---|---|---|"]
    for z, n in r.nets.items():
        out.append(f"| {z} | {n['bridge']} | {n['cidr']} | {n['gateway'] or '—'} | {n['firewall'] or '—'} | {n['purpose']} |")
    out += ["\n## Machines\n", "| ID | Host | OS | Address | Bridge | MAC (net0) | vCPU | RAM | Disk | Owner | Deputy | Set | Wazuh |",
            "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for vm in r.vms:
        addr = ", ".join((f"dhcp→{vm.get('dhcp_reserved')}" if nic["ip"] == "dhcp" else nic["ip"]) for nic in vm["nics"])
        brs = "/".join(nic["bridge"][4:] for nic in vm["nics"])
        mark = " ✱" if vm.get("review") else ""
        out.append(f"| {vm['id']} | {vm['name']}{mark} | {vm['os']} | {addr} | {brs} | `{r.mac(vm, 0)}` | {vm['cpu']} | {vm['ram']} | {vm['disk']} | "
                   f"{vm['owner']} | {r.roles[vm['owner']]['deputy']} | {vm['set']} | {vm['wazuh']} |")
    out.append("\n✱ = added or changed by the 30 Nov 2026 review (see DECISIONS.md).\n")
    o, n = capacity(r, True), capacity(r)
    out += ["## Capacity\n", "| | VMs | vCPU | RAM GB | Disk GB (thin) |", "|---|---|---|---|---|",
            f"| Original handoff (excl. new VMs, incl. SIEM resize) | {o[0]} | {o[1]} | {o[2]} | {o[3]} |",
            f"| Registry v2 | {n[0]} | {n[1]} | {n[2]} | {n[3]} |",
            "\nBackup budget: PBS deduplicates, but plan for ≥ 2× used (not allocated) disk to hold CP01, CP02, CP03 and PRAC-READY.\n"]
    w(GEN / "registry-tables.md", "\n".join(out))


def upsert(path: Path, block: str, skeleton: str):
    text = f"{BEGIN}\n{block.rstrip()}\n{END}"
    if path.exists():
        cur = path.read_text(encoding="utf-8")
        if BEGIN in cur and END in cur:
            pre, rest = cur.split(BEGIN, 1)
            _, post = rest.split(END, 1)
            path.write_text(pre + text + post, encoding="utf-8")
            return "updated"
        path.write_text(text + "\n\n" + cur, encoding="utf-8")
        return "prefixed"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(skeleton.replace("@@BLOCK@@", text), encoding="utf-8")
    return "created"


SYSTEM_SKELETON = """# @@NAME@@

@@BLOCK@@

## Build record (human-maintained — keep this current)

| Field | Value |
|---|---|
| Status | not started / building / CP01 / CP02 / CP03 / retired |
| Media file + SHA-256 | |
| OS build / version actually installed | |
| Install date (eval-licence clock starts here) | |
| Licence / activation | |

## Configuration — exact steps actually used

<!-- Commands, files changed, package versions, service ports. Paste commands, not prose. -->

## Access (vault references only — never secrets)

| Account | Purpose | Vault item | Recovery owner |
|---|---|---|---|

## Validation

| Test ID | Expected | Actual | When | Verifier | Evidence path |
|---|---|---|---|---|---|

## Recovery

| Checkpoint | Snapshot name | Backup (PBS volid) | Restore tested on | Time to restore |
|---|---|---|---|---|

## Change log

| Date | Author | Change | Approved by | Rollback |
|---|---|---|---|---|
"""


def gen_docs(r: Reg):
    created = 0
    for vm in r.vms:
        own = vm["owner"]
        fl_in, fl_out = [], []
        for f in r.flows:
            try:
                if matches(r, f["to"], vm["name"], r.primary_zone(vm)) or f["to"] == f"{vm['name']}:self":
                    fl_in.append(f)
                if matches(r, f["from"], vm["name"], r.primary_zone(vm)) or f["from"] == f"{vm['name']}:self":
                    fl_out.append(f)
            except KeyError:
                pass
        b = [f"| | |\n|---|---|",
             f"| VMID / node | {vm['id']} / {r.node_of(vm)} |",
             f"| OS (planned) | {vm['os']} |",
             f"| Template | {vm['template']} |",
             f"| vCPU / RAM / disk | {vm['cpu']} / {vm['ram']} GB / {vm['disk']} GB |",
             f"| Owner / deputy | {own} ({r.roles[own]['title']}) / {r.roles[own]['deputy']} |",
             f"| Set / boot order | {vm['set']} / {vm['boot_order']} |",
             f"| Wazuh | {vm['wazuh']} |"]
        if vm.get("review"):
            b.append(f"| Review note | {vm['review']} |")
        b.append("\n| NIC | MAC | Bridge | Zone | Address | Gateway |\n|---|---|---|---|---|---|")
        for i, nic in enumerate(vm["nics"]):
            z = r.zone_of_nic(nic)
            addr = f"DHCP reservation {vm.get('dhcp_reserved')}" if nic["ip"] == "dhcp" else nic["ip"]
            gw = nic.get("gateway", r.nets[z]["gateway"] if nic["ip"] == "dhcp" else "—") or "none"
            b.append(f"| net{i} | `{r.mac(vm, i)}` | {nic['bridge']} | {z} | {addr} | {gw} |")
        if vm["name"] not in VM_FW:
            b.append("\n**Allowed inbound flows**: " + (", ".join(f"{f['id']} ({f['from']}, {f['service']}{', gated' if f['state'] == 'gated' else ''})" for f in fl_in) or "none (same-segment only)"))
            b.append("\n**Allowed outbound flows**: " + (", ".join(f"{f['id']} ({f['to']}, {f['service']}{', gated' if f['state'] == 'gated' else ''})" for f in fl_out) or "none (same-segment only)"))
        else:
            b.append("\nFirewall: see `generated/network/opnsense-plan.md`.")
        sk = SYSTEM_SKELETON.replace("@@NAME@@", f"{vm['name']} (VMID {vm['id']})")
        if upsert(ROOT / "systems" / f"{vm['name']}.md", "\n".join(b), sk) == "created":
            created += 1
    for z, n in r.nets.items():
        hosts = r.vms_in_zone(z, include_fw=True)
        b = [f"| | |\n|---|---|", f"| Bridge | {n['bridge']} |", f"| Subnet | {n['cidr']} |",
             f"| Gateway | {n['gateway'] or 'none'} |", f"| Firewall | {n['firewall'] or 'none'} |", f"| Purpose | {n['purpose']} |",
             "\n| Host | Address |\n|---|---|"]
        for h in hosts:
            b.append(f"| {h['name']} | {r.ip_of(h, z)} |")
        rel = [f for f in r.flows if z in (r.endpoint(f['from'])[1], r.endpoint(f['to'])[1])]
        b.append("\n**Flows touching this zone**: " + (", ".join(f["id"] for f in rel) or "none — isolated"))
        sk = f"# Network {z}\n\n@@BLOCK@@\n\n## Notes, changes and test evidence (human-maintained)\n\n| Date | Author | Change / test | Evidence |\n|---|---|---|---|\n"
        if upsert(ROOT / "network" / f"{z}.md", "\n".join(b), sk) == "created":
            created += 1
    return created


# --------------------------------------------------------------------------- main
def report(r: Reg):
    for e in r.errors:
        print(f"ERROR   {e}")
    for wmsg in r.warnings:
        print(f"WARN    {wmsg}")


def summary(r: Reg):
    n = capacity(r)
    o = capacity(r, True)
    corp = [v for v in r.vms if v.get("wazuh") == "corp"]
    print(f"VMs {n[0]} | vCPU {n[1]} | RAM {n[2]} GB | disk {n[3]} GB   (without review-added VMs: {o[0]} | {o[1]} | {o[2]} | {o[3]})")
    print(f"enterprise {sum(v['set']=='enterprise' for v in r.vms)} | practice {sum(v['set']=='practice' for v in r.vms)} | corporate agents {len(corp)}")
    print(f"flows: {sum(f['state']=='baseline' for f in r.flows)} baseline, {sum(f['state']=='gated' for f in r.flows)} gated")
    for nd in r.host.get("nodes", {}):
        on = [v for v in r.vms if r.node_of(v) == nd]
        print(f"node {nd}: {len(on)} VMs | vCPU {sum(v['cpu'] for v in on)} | RAM {sum(v['ram'] for v in on)} GB | disk {sum(v['disk'] for v in on)} GB")


def main(argv):
    cmd = argv[1] if len(argv) > 1 else "check"
    r = load()
    ok = check(r)
    report(r)
    if cmd == "check":
        print("OK" if ok else f"FAILED: {len(r.errors)} error(s)")
        summary(r)
        return 0 if ok else 1
    if cmd == "summary":
        summary(r)
        return 0 if ok else 1
    if cmd == "generate":
        if not ok:
            print("Refusing to generate from an invalid registry.")
            return 1
        gen_interfaces(r)
        gen_sdn(r)
        gen_sets(r)
        gen_create(r)
        gen_clone(r)
        gen_buildsheets(r)
        gen_dhcp(r)
        gen_opnsense(r)
        gen_flow_matrix(r)
        gen_topology(r)
        gen_agents(r)
        t = gen_tests(r)
        gen_tables(r)
        c = gen_docs(r)
        print(f"generated/ rewritten; {t} flow tests; {c} new doc file(s) created")
        summary(r)
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
