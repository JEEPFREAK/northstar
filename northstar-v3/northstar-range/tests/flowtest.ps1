<#
.SYNOPSIS
  Northstar flow test — Windows runner (Windows PowerShell 5.1+).

.EXAMPLE
  .\flowtest.ps1 -Mode Run                 # test every row whose src_host is this computer
  .\flowtest.ps1 -Mode Run -Only DENY      # Phase 1: isolation rows only
  .\flowtest.ps1 -Mode Listen -Seconds 900 # (admin) Phase 1: dummy listeners + temporary firewall rules
  .\flowtest.ps1 -Mode Run -As CORP-PC01 -Csv D:\tests\expected-flows.csv

.NOTES
  ALLOW passes on OPEN or REFUSED; DENY passes on TIMEOUT or NOROUTE.
  Windows retries a refused SYN for ~2 s, so the default timeout is 4000 ms.
  Not yet executed on a real host at hand-off: dry-run it once on CORP-PC01 and fix anything odd.
#>
[CmdletBinding()]
param(
  [ValidateSet('Run', 'Listen')] [string]$Mode = 'Run',
  [string]$As = $env:COMPUTERNAME,
  [string]$Csv,
  [int]$TimeoutMs = 4000,
  [int]$Seconds = 900,
  [string]$OutDir = '.',
  [ValidateSet('', 'ALLOW', 'DENY')] [string]$Only = ''
)
$ErrorActionPreference = 'Stop'
$me = $As.ToUpper()

if (-not $Csv) {
  $candidates = @(
    (Join-Path $PSScriptRoot 'expected-flows.csv'),
    (Join-Path $PSScriptRoot '..\generated\tests\expected-flows.csv'),
    '.\expected-flows.csv')
  $Csv = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
  if (-not $Csv) { throw 'expected-flows.csv not found; pass -Csv' }
}
$rows = Import-Csv -Path $Csv

function Test-TcpPath([string]$Ip, [int]$Port, [int]$Ms) {
  $client = New-Object System.Net.Sockets.TcpClient
  try {
    $ar = $client.BeginConnect($Ip, $Port, $null, $null)
    if (-not $ar.AsyncWaitHandle.WaitOne($Ms)) { return 'TIMEOUT' }
    try { $client.EndConnect($ar); return 'OPEN' }
    catch {
      $e = $_.Exception
      while ($e -and -not ($e -is [System.Net.Sockets.SocketException])) { $e = $e.InnerException }
      if (-not $e) { return 'ERROR' }
      switch ($e.SocketErrorCode.ToString()) {
        'ConnectionRefused'  { return 'REFUSED' }
        'HostUnreachable'    { return 'NOROUTE' }
        'NetworkUnreachable' { return 'NOROUTE' }
        'TimedOut'           { return 'TIMEOUT' }
        default              { return "ERROR-$($e.SocketErrorCode)" }
      }
    }
  }
  finally { $client.Close() }
}

if ($Mode -eq 'Run') {
  $ts = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
  $out = Join-Path $OutDir "evidence-$me-$ts.csv"
  $results = New-Object System.Collections.Generic.List[object]
  foreach ($r in ($rows | Where-Object { $_.src_host -eq $me -and (-not $Only -or $_.expect -eq $Only) })) {
    if (-not $r.dst_ip -or $r.dst_ip -like '*SET-ME*') { $res = 'SKIPPED'; $verdict = 'SKIP' }
    else {
      $res = Test-TcpPath $r.dst_ip ([int]$r.port) $TimeoutMs
      $ok = (($r.expect -eq 'ALLOW') -and ($res -in 'OPEN', 'REFUSED')) -or
            (($r.expect -eq 'DENY')  -and ($res -in 'TIMEOUT', 'NOROUTE'))
      $verdict = if ($ok) { 'PASS' } else { 'FAIL' }
    }
    '{0,-6} {1,-5} {2,-24} {3,-15} {4,-6} {5,-5} {6,-8} {7}' -f $r.test_id, $verdict, $r.dst_host, $r.dst_ip, $r.port, $r.expect, $res, $r.flow | Write-Host
    $results.Add([pscustomobject]@{
      test_id = $r.test_id; src_host = $r.src_host; dst_host = $r.dst_host; dst_ip = $r.dst_ip; proto = $r.proto
      port = $r.port; expect = $r.expect; result = $res; verdict = $verdict; flow = $r.flow; note = $r.note
      utc = (Get-Date).ToUniversalTime().ToString('s') + 'Z' })
  }
  $results | Export-Csv -NoTypeInformation -Path $out
  $p = @($results | Where-Object verdict -eq 'PASS').Count
  $f = @($results | Where-Object verdict -eq 'FAIL').Count
  $s = @($results | Where-Object verdict -eq 'SKIP').Count
  Write-Host '---'
  Write-Host "${me}: $p PASS, $f FAIL, $s SKIP of $($results.Count)  ->  $out"
  if ($results.Count -eq 0) { Write-Warning "No rows for '$me' - use -As NAME" }
  if ($f -gt 0 -or $results.Count -eq 0) { exit 1 } else { exit 0 }
}

# ---- Listen mode (run as Administrator)
$ports = $rows | Where-Object { $_.dst_host -eq $me -and $_.expect -eq 'ALLOW' -and $_.proto -eq 'tcp' } |
         ForEach-Object { [int]$_.port } | Sort-Object -Unique
if (-not $ports) { Write-Host "No ALLOW rows target $me"; exit 0 }
$listeners = @(); $rules = @()
try {
  foreach ($p in $ports) {
    try {
      $l = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $p)
      $l.Start(); $listeners += $l
      $name = "NS-flowtest-$p"
      New-NetFirewallRule -DisplayName $name -Direction Inbound -Protocol TCP -LocalPort $p -Action Allow | Out-Null
      $rules += $name
      Write-Host "  listening $p (temporary firewall rule $name)"
    }
    catch { Write-Host "  ${p}: in use - a real service probably owns it (fine)" }
  }
  $deadline = (Get-Date).AddSeconds($Seconds)
  while ((Get-Date) -lt $deadline) {
    foreach ($l in $listeners) {
      while ($l.Pending()) {
        $c = $l.AcceptTcpClient()
        Write-Host ("{0:HH:mm:ss} connection on {1} from {2}" -f (Get-Date), $l.LocalEndpoint.Port, $c.Client.RemoteEndPoint)
        $c.Close()
      }
    }
    Start-Sleep -Milliseconds 200
  }
}
finally {
  foreach ($l in $listeners) { $l.Stop() }
  foreach ($n in $rules) { Remove-NetFirewallRule -DisplayName $n -ErrorAction SilentlyContinue }
  Write-Host 'Listeners stopped; temporary firewall rules removed.'
}
