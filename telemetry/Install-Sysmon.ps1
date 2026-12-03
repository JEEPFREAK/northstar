<#
.SYNOPSIS
  Install or update Sysmon with the lab configuration (offline, from the ns-tools ISO).

.EXAMPLE
  .\Install-Sysmon.ps1                 # Sysmon64.exe + sysmonconfig.xml next to this script

.NOTES
  Run as Administrator on all nine Windows hosts. Use a maintained community configuration
  (record which one + its SHA-256 in the artifact manifest). Older OSes (e.g. Server 2008 R2)
  may need an older Sysmon build: check in Phase 1 (runbooks/07).
#>
[CmdletBinding()]
param([string]$Config = (Join-Path $PSScriptRoot 'sysmonconfig.xml'))
$ErrorActionPreference = 'Stop'
$exe = Join-Path $PSScriptRoot 'Sysmon64.exe'
foreach ($f in $exe, $Config) { if (-not (Test-Path $f)) { throw "missing $f" } }

if (Get-Service -Name Sysmon64 -ErrorAction SilentlyContinue) {
  Write-Host 'Sysmon present - updating configuration'
  & $exe -c $Config
} else {
  Write-Host 'Installing Sysmon'
  & $exe -accepteula -i $Config
}
if ($LASTEXITCODE -ne 0) { throw "Sysmon exited $LASTEXITCODE" }
Start-Sleep -Seconds 3
$n = (Get-WinEvent -LogName 'Microsoft-Windows-Sysmon/Operational' -MaxEvents 5 -ErrorAction SilentlyContinue | Measure-Object).Count
if ($n -gt 0) { Write-Host "OK: Sysmon is logging ($n recent events)" } else { Write-Warning 'No Sysmon events yet - check the service' }
