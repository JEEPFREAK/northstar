<#
.SYNOPSIS
  Build the Northstar AD content on CORP-DC01 (after promotion): OUs, department
  groups, 16 fictional employees, service accounts, and the lab baseline GPO.
  Idempotent: safe to re-run; existing objects are left alone.

.DESCRIPTION
  This creates the FUNCTIONAL enterprise (CP02 state). It deliberately creates
  NO training weaknesses — those are applied later from the instructor-only
  scenario manifest, after CP02 is captured.

  Passwords: random per account, written ONCE to -CredentialOut for import into
  the team vault. Import, verify, then delete the file (runbooks/05).

.EXAMPLE
  .\New-NorthstarDirectory.ps1 -WhatIf          # show what would change
  .\New-NorthstarDirectory.ps1 -CredentialOut C:\Temp\ns-initial-creds.csv

.NOTES
  Run as Domain Admin on CORP-DC01 with Windows PowerShell 5.1.
  Not yet executed on a real DC at hand-off: run with -WhatIf first.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
  [string]$UsersCsv = (Join-Path $PSScriptRoot 'users.csv'),
  [string]$CredentialOut = 'C:\Temp\northstar-initial-credentials.csv'
)
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
Import-Module GroupPolicy

$domain  = Get-ADDomain
$root    = $domain.DistinguishedName
$upn     = $domain.DNSRoot
$baseOU  = "OU=Northstar,$root"
$depts   = 'Management', 'Finance', 'HumanResources', 'IT', 'Operations', 'Projects'
$creds   = New-Object System.Collections.Generic.List[object]

function New-RandomPassword([int]$Length = 20) {
  $sets = @('ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnopqrstuvwxyz', '23456789', '!@#$%^&*-_=+')
  $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
  $bytes = New-Object byte[] ($Length)
  $rng.GetBytes($bytes)
  $all = -join $sets
  $chars = for ($i = 0; $i -lt $Length; $i++) {
    $set = if ($i -lt $sets.Count) { $sets[$i] } else { $all }   # guarantees one of each class
    $set[$bytes[$i] % $set.Length]
  }
  -join ($chars | Sort-Object { Get-Random })
}

function Ensure-OU([string]$Name, [string]$Path) {
  $dn = "OU=$Name,$Path"
  if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -ErrorAction SilentlyContinue)) {
    if ($PSCmdlet.ShouldProcess($dn, 'Create OU')) {
      New-ADOrganizationalUnit -Name $Name -Path $Path -ProtectedFromAccidentalDeletion $true
    }
  }
  $dn
}

function Ensure-Group([string]$Name, [string]$Path, [string]$Description) {
  if (-not (Get-ADGroup -Filter "SamAccountName -eq '$Name'" -ErrorAction SilentlyContinue)) {
    if ($PSCmdlet.ShouldProcess($Name, 'Create group')) {
      New-ADGroup -Name $Name -SamAccountName $Name -GroupScope Global -GroupCategory Security -Path $Path -Description $Description
    }
  }
}

function Ensure-User($Sam, $Given, $Sur, $Dept, $Title, $Path, $Description) {
  if (Get-ADUser -Filter "SamAccountName -eq '$Sam'" -ErrorAction SilentlyContinue) { return }
  $pw = New-RandomPassword
  if ($PSCmdlet.ShouldProcess($Sam, 'Create user')) {
    New-ADUser -SamAccountName $Sam -UserPrincipalName "$Sam@$upn" -Name "$Given $Sur" -GivenName $Given -Surname $Sur `
      -DisplayName "$Given $Sur" -Department $Dept -Title $Title -Company 'Northstar Industries (FICTIONAL)' `
      -Description $Description -Path $Path -Enabled $true -ChangePasswordAtLogon $false `
      -AccountPassword (ConvertTo-SecureString $pw -AsPlainText -Force)
    $creds.Add([pscustomobject]@{ Account = "$Sam@$upn"; Password = $pw; Purpose = $Description })
  }
}

# ---- OUs
$ou      = Ensure-OU 'Northstar' $root
$ouUsers = Ensure-OU 'Users' $baseOU
$ouGrp   = Ensure-OU 'Groups' $baseOU
$ouSvc   = Ensure-OU 'ServiceAccounts' $baseOU
$null    = Ensure-OU 'Workstations' $baseOU
$null    = Ensure-OU 'Servers' $baseOU
$deptOU  = @{}
foreach ($d in $depts) { $deptOU[$d] = Ensure-OU $d $ouUsers }

# ---- Groups (GG_ = global/role group, used for share ACLs)
foreach ($d in $depts) { Ensure-Group "GG_$d" $ouGrp "All $d staff (fictional)" }
Ensure-Group 'GG_AllStaff' $ouGrp 'Every fictional employee'

# ---- Employees
$people = Import-Csv $UsersCsv
foreach ($p in $people) {
  if ($depts -notcontains $p.Department) { throw "Unknown department '$($p.Department)' for $($p.SamAccountName)" }
  Ensure-User $p.SamAccountName $p.GivenName $p.Surname $p.Department $p.Title $deptOU[$p.Department] "Fictional employee; primary PC $($p.Workstation)"
  if (-not $WhatIfPreference) {
    Add-ADGroupMember -Identity "GG_$($p.Department)" -Members $p.SamAccountName
    Add-ADGroupMember -Identity 'GG_AllStaff' -Members $p.SamAccountName
  }
}

# ---- Service accounts (strong random passwords; any weakness is a scenario change, not this script)
Ensure-User 'svc-backup' 'Service' 'Backup' 'IT' 'Service account' $ouSvc 'File server backup job (lab)'
Ensure-User 'svc-webapp' 'Service' 'WebApp' 'IT' 'Service account' $ouSvc 'Intranet application identity (lab)'

# ---- Baseline GPO: settings that make the lab observable and resettable
$gpoName = 'NS-Baseline-Observability'
$gpo = Get-GPO -Name $gpoName -ErrorAction SilentlyContinue
if (-not $gpo -and $PSCmdlet.ShouldProcess($gpoName, 'Create GPO')) { $gpo = New-GPO -Name $gpoName -Comment 'Northstar lab baseline (registry-based settings)' }
if ($gpo -and -not $WhatIfPreference) {
  # Command line in process-creation events (4688)
  Set-GPRegistryValue -Name $gpoName -Key 'HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System\Audit' -ValueName 'ProcessCreationIncludeCmdLine_Enabled' -Type DWord -Value 1 | Out-Null
  # PowerShell script block logging (4104)
  Set-GPRegistryValue -Name $gpoName -Key 'HKLM\Software\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging' -ValueName 'EnableScriptBlockLogging' -Type DWord -Value 1 | Out-Null
  # Lab only: stop machine-account password rotation so restoring the DC or a
  # member from different checkpoints does not break the domain trust.
  Set-GPRegistryValue -Name $gpoName -Key 'HKLM\System\CurrentControlSet\Services\Netlogon\Parameters' -ValueName 'DisablePasswordChange' -Type DWord -Value 1 | Out-Null
  foreach ($target in $root) {
    if ((Get-GPInheritance -Target $target).GpoLinks.DisplayName -notcontains $gpoName) {
      New-GPLink -Name $gpoName -Target $target -LinkEnabled Yes | Out-Null
    }
  }
}
Write-Host 'Advanced Audit Policy (logon, object access: file system, process creation, account management,'
Write-Host 'DS access) is NOT registry-based: configure it in GPMC on the same GPO - see runbooks/05.'

# ---- Credentials hand-off
if ($creds.Count -gt 0 -and -not $WhatIfPreference) {
  New-Item -ItemType Directory -Force -Path (Split-Path $CredentialOut) | Out-Null
  $creds | Export-Csv -NoTypeInformation -Path $CredentialOut
  Write-Warning "$($creds.Count) new credential(s) written to $CredentialOut. Import into the vault, verify one login, then DELETE the file."
}
Write-Host "Done. Users: $(@(Get-ADUser -SearchBase $ouUsers -Filter *).Count) under $ouUsers"
