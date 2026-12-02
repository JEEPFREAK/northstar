<#
.SYNOPSIS
  Install + enrol the Wazuh agent on a Windows lab host (offline, from the ns-tools ISO).

.EXAMPLE
  .\Install-WazuhAgent.ps1 -Groups windows-servers,atk04
  .\Install-WazuhAgent.ps1 -Groups windows-workstations -Manager 10.10.50.10

.NOTES
  Run as Administrator. Groups come from generated/telemetry/agent-plan.md.
  Expects wazuh-agent-<version>.msi next to this script. The enrolment password is prompted
  for (vault Doc row "Wazuh enrolment password"). Keep that password letters+digits only:
  it is passed to msiexec as a property.
  Not yet executed on a real host at hand-off: try it on one workstation first.
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory)] [string[]]$Groups,
  [string]$Manager = '10.10.50.10'
)
$ErrorActionPreference = 'Stop'
$msi = Get-ChildItem -Path $PSScriptRoot -Filter 'wazuh-agent-*.msi' | Sort-Object Name | Select-Object -Last 1
if (-not $msi) { throw "No wazuh-agent-*.msi next to this script" }
if (Get-Service -Name WazuhSvc -ErrorAction SilentlyContinue) { throw 'Wazuh agent already installed. Uninstall first if re-enrolling.' }

$sec = Read-Host -AsSecureString 'Wazuh enrolment password'
$pw = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
if ($pw -notmatch '^[A-Za-z0-9]+$') { throw 'Enrolment password must be letters and digits only (msiexec property).' }
$groupList = ($Groups -join ',')

Write-Host "Installing $($msi.Name) -> manager $Manager, groups $groupList, name $env:COMPUTERNAME"
$msiArgs = @('/i', "`"$($msi.FullName)`"", '/qn',
          "WAZUH_MANAGER=$Manager", "WAZUH_REGISTRATION_SERVER=$Manager",
          "WAZUH_REGISTRATION_PASSWORD=$pw", "WAZUH_AGENT_GROUP=$groupList",
          "WAZUH_AGENT_NAME=$env:COMPUTERNAME")
$p = Start-Process -FilePath msiexec.exe -ArgumentList $msiArgs -Wait -PassThru
$pw = $null
if ($p.ExitCode -ne 0) { throw "msiexec exited $($p.ExitCode)" }

Start-Service WazuhSvc
$log = Join-Path ${env:ProgramFiles(x86)} 'ossec-agent\ossec.log'
for ($i = 0; $i -lt 30; $i++) {
  if ((Test-Path $log) -and (Select-String -Path $log -Pattern 'Connected to the server' -Quiet)) {
    Write-Host "OK: $((Select-String -Path $log -Pattern 'Connected to the server' | Select-Object -Last 1).Line)"
    exit 0
  }
  Start-Sleep -Seconds 2
}
Write-Warning 'Not connected after 60 s. Check flows F09-F11 (tcp/1514-1515), that the group exists on the manager, and the password.'
if (Test-Path $log) { Get-Content $log -Tail 20 }
exit 1
