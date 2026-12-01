#!/usr/bin/env bash
# Northstar flow test — Linux/Kali runner. Proves the firewall matrix from
# inside the lab and writes a timestamped evidence CSV.
#
#   ./flowtest.sh run       [--as HOST] [--csv FILE] [--timeout SEC] [--out DIR] [--only ALLOW|DENY]
#   sudo ./flowtest.sh listen [--as HOST] [--csv FILE] [--seconds N]
#   ./flowtest.sh ipv6scan  [--as HOST] [--l2 FILE] [--iface IF]
#
# run      : every row whose src_host is this machine. ALLOW passes on OPEN or
#            REFUSED (packet reached the host); DENY passes on TIMEOUT or NOROUTE.
#            Phase 1 (default deny only): --only DENY.  Phase 2+: everything.
# listen   : Phase 1 helper — opens dummy listeners on every port this host must
#            accept, so ALLOW tests work before real services exist.
# ipv6scan : pings ff02::1 and fails on any neighbour whose MAC is not registered
#            on this segment (catches the Proxmox host answering via link-local).
#
# Bring the files in on the "tools" ISO (runbooks/02); no network needed.
# shellcheck disable=SC2015,SC2016,SC2086  # intentional: literal $0/$1 for bash -c, split port list
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
mode=${1:-help}; shift || true
me=$(hostname -s | tr '[:lower:]' '[:upper:]')
csvf=""; l2f=""; tmo=3; secs=900; outdir="."; iface=""; only=""
while (( $# )); do
  case "$1" in
    --as) me=$2; shift ;;
    --csv) csvf=$2; shift ;;
    --l2) l2f=$2; shift ;;
    --timeout) tmo=$2; shift ;;
    --seconds) secs=$2; shift ;;
    --out) outdir=$2; shift ;;
    --iface) iface=$2; shift ;;
    --only) only=$2; shift ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
  shift
done
find_file() { local f; for f in "$here/$1" "$here/../generated/tests/$1" "./$1"; do [[ -r "$f" ]] && { echo "$f"; return 0; }; done; return 1; }
[[ -n "$csvf" ]] || csvf=$(find_file expected-flows.csv) || { echo "expected-flows.csv not found" >&2; exit 2; }
[[ -n "$l2f" ]]  || l2f=$(find_file expected-l2.csv || true)

probe() {
  local ip=$1 port=$2 err rc
  err=$(timeout "$tmo" bash -c 'exec 3<>"/dev/tcp/$0/$1"' "$ip" "$port" 2>&1); rc=$?
  if (( rc == 0 )); then echo OPEN
  elif (( rc == 124 )); then echo TIMEOUT
  elif [[ "$err" == *refused* ]]; then echo REFUSED
  elif [[ "$err" == *"No route"* || "$err" == *nreachable* ]]; then echo NOROUTE
  else echo "ERROR"
  fi
}

case "$mode" in
run)
  ts=$(date -u +%Y%m%dT%H%M%SZ)
  out="$outdir/evidence-$me-$ts.csv"
  echo "test_id,src_host,dst_host,dst_ip,proto,port,expect,result,verdict,flow,note,utc" > "$out"
  pass=0; failc=0; skip=0
  while IFS=, read -r tid src _os dhost dip proto port expect flow note; do
    [[ "$tid" == test_id || "$src" != "$me" ]] && continue
    [[ -n "$only" && "$expect" != "$only" ]] && continue
    if [[ "$dip" == *SET-ME* || -z "$dip" ]]; then res=SKIPPED; v=SKIP; skip=$((skip+1))
    else
      res=$(probe "$dip" "$port")
      case "$expect:$res" in
        ALLOW:OPEN|ALLOW:REFUSED|DENY:TIMEOUT|DENY:NOROUTE) v=PASS; pass=$((pass+1)) ;;
        *) v=FAIL; failc=$((failc+1)) ;;
      esac
    fi
    printf '%-6s %-5s %-24s %-15s %-6s %-5s %-8s %s\n' "$tid" "$v" "$dhost" "$dip" "$port" "$expect" "$res" "$flow"
    echo "$tid,$src,$dhost,$dip,$proto,$port,$expect,$res,$v,$flow,\"$note\",$(date -u +%FT%TZ)" >> "$out"
  done < "$csvf"
  total=$((pass + failc + skip))
  echo "---"
  echo "$me: $pass PASS, $failc FAIL, $skip SKIP of $total  →  $out"
  (( total > 0 )) || echo "No rows for '$me' — wrong hostname? use --as NAME"
  (( failc == 0 && total > 0 ))
  ;;
listen)
  ports=$(awk -F, -v me="$me" '$4==me && $8=="ALLOW" && $6=="tcp"{print $7}' "$csvf" | sort -un | tr '\n' ' ')
  [[ -n "$ports" ]] || { echo "No ALLOW rows target $me"; exit 0; }
  echo "Listening on: $ports for ${secs}s (Ctrl-C to stop)"
  python3 - "$secs" $ports <<'PY'
import selectors, socket, sys, time
deadline = time.time() + int(sys.argv[1])
sel = selectors.DefaultSelector()
for p in map(int, sys.argv[2:]):
    s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        s.bind(("0.0.0.0", p)); s.listen(16); s.setblocking(False)
        sel.register(s, selectors.EVENT_READ, p); print(f"  listening {p}")
    except OSError as e:
        print(f"  {p}: {e.strerror} — a real service probably already owns it (fine)")
while time.time() < deadline:
    for key, _ in sel.select(timeout=1):
        c, addr = key.fileobj.accept()
        print(f"{time.strftime('%H:%M:%S')} connection on {key.data} from {addr[0]}", flush=True)
        c.close()
PY
  ;;
ipv6scan)
  [[ -n "$iface" ]] || iface=$(ip -o link show | awk -F': ' '$2!="lo"{print $2; exit}' | cut -d@ -f1)
  [[ -n "$l2f" ]] || { echo "expected-l2.csv not found" >&2; exit 2; }
  bridges=$(awk -F, -v me="$me" '$3==me{print $1}' "$l2f" | sort -u)
  [[ -n "$bridges" ]] || { echo "$me not in expected-l2.csv — use --as NAME" >&2; exit 2; }
  allowed=$(awk -F, -v b="$(tr '\n' ' ' <<<"$bridges")" 'BEGIN{n=split(b,a," ");for(i=1;i<=n;i++)ok[a[i]]=1} ok[$1]{print tolower($2)}' "$l2f")
  ping -6 -c 3 -w 5 -I "$iface" ff02::1 >/dev/null 2>&1
  bad=0
  echo "segment(s): $bridges  iface: $iface"
  while read -r mac; do
    [[ -z "$mac" ]] && continue
    if grep -qx "$mac" <<<"$allowed"; then echo "ok    $mac $(awk -F, -v m="$mac" 'tolower($2)==m{print $3}' "$l2f" | head -1)"
    else echo "FAIL  $mac is NOT registered on this segment (Proxmox host? rogue VM?)"; bad=1; fi
  done < <(ip -6 neigh show dev "$iface" | awk '{for(i=1;i<=NF;i++) if($i=="lladdr") print tolower($(i+1))}' | sort -u)
  if [[ -n "$(ip -6 addr show dev "$iface" scope global)" ]]; then echo "FAIL  global IPv6 address present (rogue router advertisement?)"; bad=1; fi
  if [[ -n "$(ip -6 route show default)" ]]; then echo "FAIL  IPv6 default route present"; bad=1; fi
  (( bad == 0 )) && echo "PASS  ipv6scan $me" || { echo "FAIL  ipv6scan $me"; exit 1; }
  ;;
*)
  sed -n '2,20p' "$0"; exit 2 ;;
esac
