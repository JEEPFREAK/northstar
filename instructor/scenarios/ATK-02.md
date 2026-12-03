# ATK-02 — Log4Shell on the Northstar Minecraft server (DRAFT manifest)

Ported from the instructor's "561 ENV SETUP" notes (put them in `instructor/reference/`) (flat 192.168.0.0/24 lab) to the segmented, offline range.
The step-by-step chain stays in those notes (`reference/`); this manifest records what must change, what must be staged,
and how it's verified and reset.

1. **ID / title / tier:** ATK-02 / Log4Shell RCE → kernel privilege escalation → cron persistence / core
2. **Learning objective.** Red: exploit an exposed, out-of-date Java service from the Internet, escalate, persist.
   Blue: detect the JNDI string, the egress callbacks, the shell under a service account, the privilege-escalation
   pattern and the persistence; then scope and report.
3. **Target VM and exact versions:** DMZ-MC01 10.10.20.20. Ubuntu 20.04.1 (kernel ____ held), JRE 8u181, Minecraft 1.8.8
   (sha256 ____), `online-mode=false`, service user `minecraft`. Build: `runbooks/06`.

4. **Weakness to introduce.** None beyond the build itself: the versions *are* the weakness. Confirm after CP02 that the
   kernel and Java versions are unchanged.

5. **Flows.** F02 (EXT → MC01 tcp/25565, baseline). **G01** (MC01 → EXT tcp/1389, 8000, 9999, 9001; gated, logged).
   Open G01 for the scenario window only; record who opened and closed it and when.

### Porting table (old notes → range)

| Old notes | Range |
|---|---|
| Minecraft-Server `192.168.0.22` | DMZ-MC01 `10.10.20.20` |
| Attacker-Kali `192.168.0.20` (LDAP referrer :1389, HTTP :8000, listeners :9999 / :9001) | EXT-RED01 `10.10.10.21` or EXT-RED02 `10.10.10.22`, same ports |
| `Log4jShell.java` host `192.168.0.17` | **Bug in the notes: should have been the Kali (.20).** Set to the Red Kali's 10.10.10.x |
| Attacker-Ubuntu `192.168.0.23` hosting the privesc build + `.cronback.sh` | Hosted from the Red Kali on :8000; the build itself is prepared in advance (below) |
| Cameron's desktop `192.168.0.11` serving JRE/JDK/jar | Artifact ISOs (engineers' for the target; instructor-only ISO for Red tooling) |
| Minecraft client 1.8.8 on "any device" | DEC-025: offline scripted client on the Red Kali (to be proven) |
| `user`/`user`, `kali`/`kali` | Individual accounts; vault Doc rows |

### Red-side staging (DEC-027) — instructor-only ISO, attached to EXT-RED01/02 for the scenario window

| Item | Why it can't be done in the lab | Status / sha256 |
|---|---|---|
| JDK 8u181 tarball | Downloaded from Oracle's archive (account needed) | |
| LDAP-referrer jar, built outside with Maven | Maven fetches dependencies from the Internet | |
| Compiled class from your `Log4jShell.java`, host/port set for the range (or build it on the Kali with the staged JDK) | — | |
| Privilege-escalation binary, built on a matching Ubuntu 20.04 system | Repo clone + compiler + matching libraries (your Attacker-Ubuntu's job) | |
| Offline Minecraft client + its dependencies (DEC-025) | Normal clients sign in online | |

6. **Expected telemetry (E4).** Rules 100200–100202 and FIM on the cron directories and `/var/tmp` (runbooks/07 §ATK-02; `telemetry/` installs them), plus
   firewall log entries for G01 ports. Each signal must be shown **even if the exploit fails**: the JNDI string and the
   blocked G01 attempt fire with G01 closed.

7. **Test procedure / pass criteria.** Run the chain from the notes with the porting table applied. Pass:
   - shell as `minecraft`, then root, then a persistence callback on 9001
   - all of §6 visible in Wazuh within 5 minutes
   - G01 closed afterwards and the 9001 beacon then appears as **blocked** in the firewall log

   **Reset:** roll back DMZ-MC01 and both firewalls to CP03 (runbooks/10 §1b). Never clean up by hand: the cron job, `/var/tmp` files
   and the privesc leftovers survive a manual cleanup too easily. Time the reset: ____ min.

   **Second half (week 8+):** change the flag and its location; the people now on Red watched this attack from the Blue side.

8. **Approval:** overseer ____ date ____ · independent verifier ____ · deputy ____
9. **Change log:** 2026-12-01 drafted from "561 ENV SETUP" notes.
