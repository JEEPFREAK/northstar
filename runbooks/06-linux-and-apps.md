# 06 — Linux and applications

## Every Ubuntu/Kali VM

- Hostname = registry name. Static IPs via netplan exactly as in `systems/<HOST>.md`; DHCP for PC07/PC08.
- `qemu-guest-agent` and `chrony` from the offline package ISO; chrony server = the zone's firewall address (DC01 for domain-joined desktops if you realm-join them).
- Server time zone UTC.
- **If cloned from a template** (8005/8006), before first boot on the network:
  ```bash
  sudo truncate -s 0 /etc/machine-id && sudo rm -f /var/lib/dbus/machine-id
  sudo rm -f /etc/ssh/ssh_host_* && sudo dpkg-reconfigure openssh-server
  ```
  Identical machine-ids make cloned Ubuntu desktops present the same DHCP client identity — PC07 and PC08 would fight
  over one lease. Never put a Wazuh agent in a template (duplicate agent keys).

## Practice lane (Phase 1 exception)

| VM | Setup |
|---|---|
| PRAC-WEB01 | DVWA on tcp/80 and OWASP Juice Shop on tcp/3000 (record the real ports in the build record and the intern worksheet). Prefer containers loaded from `docker save` tarballs: resetting is then `docker compose down -v && docker compose up -d`, faster than a snapshot. Wazuh agent → PRAC-SIEM01. |
| PRAC-LEGACY01 | Metasploitable2: `qm disk import 331 Metasploitable.vmdk <storage>`, attach as IDE, NIC model e1000 (it is too old for VirtIO). Set static 10.10.70.20/24 in `/etc/network/interfaces`, no gateway. Forward syslog to 10.10.70.30. Change nothing else. |
| All practice VMs | One NIC on vmbr70, **no gateway**, no enterprise credentials reused. Snapshot PRAC-READY after verification. |

## Enterprise applications (Phase 2)

Pin every version in the build record and the package manifest. Synthetic users and data only.

| VM | App | Notes |
|---|---|---|
| DMZ-WEB01 | Company website / ATK-01 target | See DEC-013 (don't repeat practice DVWA verbatim). Apache/nginx access + error logs to Wazuh. |
| DMZ-MC01 | Minecraft Java server, ATK-02 | See the dedicated section below. |
| DMZ-DEV01 | Jenkins LTS (pinned) + JDK | ATK-03 access-control test. Collect Jenkins logs (journald or file, depending on package). |
| CORP-PC07/08 | Ubuntu desktops | PC08 is a baseline: no weaknesses, ever. |
| EXT-NOISE01 | Noisemaker | Benign, labelled HTTP to DMZ-WEB01 and DNS via FW-EDGE01 on a timer (cron/systemd timer), e.g. User-Agent `NorthstarNoise/1.0`. Not a Wazuh agent (DEC-017). |

Before CP02: reboot each app VM and confirm services come back by themselves (`systemctl is-enabled`).

## DMZ-MC01 — Log4Shell target (ATK-02), from the overseer's prior lab ("561 ENV SETUP")

**Only the target build and its detection live here.** The attacker chain (LDAP referrer, class file, shell, privilege
escalation, persistence) is the instructor's existing writeup and lives in `northstar-instructor/scenarios/ATK-02.md`.

### What changes from the original flat-network notes

| Original notes | In the range | Why |
|---|---|---|
| Target `192.168.0.22`, Kali `.20`, Attacker-Ubuntu `.23`, file host `.11` on one flat network | Target **10.10.20.20** (DMZ), Red Kali **10.10.10.21/.22** (EXT); traffic crosses FW-EDGE01 | Segmented range |
| Ubuntu 20.04.1 | **Exactly 20.04.1, GA kernel, held, never updated** (template `ubuntu2004`) | The privilege-escalation step targets that kernel. One `apt upgrade` silently kills the scenario |
| Files pulled with `wget` from a desktop `http.server` | JRE 8u181 + `server.jar` come from the **artifact ISO**, hashed | No Internet, no ad-hoc file hosts on the corporate side |
| Server started by hand in a shell as `user` | systemd service as unprivileged `minecraft`, **no sandboxing** | Survives reboots and CP restores; sandboxing (NoNewPrivileges, ProtectSystem, PrivateTmp) would break the privesc and `/var/tmp` persistence steps |
| Server in online mode, client authenticates with Mojang | `online-mode=false` | Offline lab: an online-mode server rejects every login. See DEC-025 for the client side |
| Kali runs `apt install maven`, `git clone`, `mvn package` | Red-side tooling is **pre-built outside and staged** from the instructor artifact store (DEC-027) | Maven downloads its dependencies from the Internet, so it fails in the lab |
| Default-allow network | Callbacks need **gated flow G01** (DMZ-MC01 → EXT: 1389, 8000, 9999, 9001), enabled only for the exercise window | The callback becomes a logged, deliberate path, and Blue's clearest signal |

### Target build (E3)

1. Clone from template 8008 (`ubuntu2004`) or install from `ubuntu-20.04.1-live-server-amd64.iso`. In the installer **do not** take
   the "update the installer" offer or any updates. Static 10.10.20.20/24, gateway 10.10.20.1, DNS 10.10.20.1.
2. Freeze the kernel and turn off automatic updates, then record the kernel version:
   ```bash
   sudo systemctl disable --now unattended-upgrades apt-daily.timer apt-daily-upgrade.timer
   sudo apt-mark hold linux-generic linux-image-generic linux-headers-generic "linux-image-$(uname -r)"
   uname -r            # → systems/DMZ-MC01.md build record. CP03 check: must still match.
   sysctl kernel.unprivileged_userns_clone   # must stay 1 (Ubuntu default) — do not harden
   ```
   When installing `qemu-guest-agent`, `chrony`, `auditd` and the Wazuh agent from the offline package ISO, check that apt
   proposes **no** `linux-*` packages.
3. JRE 8u181 from the artifact ISO → `/usr/lib/jvm/jre1.8.0_181`, set as the default `java` with `update-alternatives` (as in the notes).
   `java -version` must say `1.8.0_181`. The vulnerable bit is the combination of Minecraft 1.8.8's bundled log4j and this
   pre-8u191 JRE, which still allows remote class loading.
4. Minecraft 1.8.8 `server.jar` → `/opt/minecraft` (owned by `minecraft`), `eula=true`, and in `server.properties`:
   `online-mode=false`, `server-ip=10.10.20.20`, `motd=Northstar Industries`.
5. `/etc/systemd/system/minecraft.service`:
   ```ini
   [Unit]
   Description=Northstar Minecraft 1.8.8 (ATK-02 target)
   After=network-online.target
   [Service]
   User=minecraft
   WorkingDirectory=/opt/minecraft
   ExecStart=/usr/lib/jvm/jre1.8.0_181/bin/java -Xmx2500M -Xms2500M -jar server.jar nogui
   Restart=on-failure
   # Deliberately no sandboxing options: the scenario depends on a plain service.
   [Install]
   WantedBy=multi-user.target
   ```
   `systemctl enable --now minecraft`; reboot once and confirm it returns.
6. Functional check **with G01 closed**: a client in EXT can join and chat (F02). The game works; only the callback is gated.
7. Record in `systems/DMZ-MC01.md`: kernel, `java -version`, SHA-256 of `server.jar` and the JRE tarball, unit file. Then CP02.

### Blue detection (E4)

Configuration is in runbooks/07 §ATK-02. Signals to demonstrate in Phase 3, each **independently of whether the exploit worked**:
JNDI string in `latest.log`; firewall log of DMZ-MC01 → EXT on 1389/8000/9999/9001 (blocked when G01 is off, passed and
logged when on); `java` spawning a shell under the `minecraft` account; unprivileged mount/unshare (privesc pattern); new
cron entry and file in `/var/tmp` (persistence). The persistence beacon keeps hitting the firewall every two minutes, even after
G01 is closed. That's a good Blue exercise, and it's why the reset must be a CP03 rollback, not a cleanup by hand.
