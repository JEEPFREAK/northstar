<#
.SYNOPSIS
  Create the eight synthetic department shares on CORP-FS01 with NTFS
  permissions, object-access auditing (SACL) and a few clearly fake files.
  Idempotent. Run as Domain Admin on CORP-FS01 after New-NorthstarDirectory.ps1.

.EXAMPLE
  .\New-NorthstarShares.ps1 -WhatIf
  .\New-NorthstarShares.ps1 -Root D:\Shares

.NOTES
  Share-level permission = Authenticated Users: Change. Real control is NTFS.
  Requires the "Audit File System" advanced audit subcategory (runbooks/05) for
  the SACL to produce 4663 events in Wazuh.
  Not yet executed on a real host at hand-off: run with -WhatIf first.
#>
[CmdletBinding(SupportsShouldProcess)]
param([string]$Root = 'C:\Shares')
$ErrorActionPreference = 'Stop'
$nb = (Get-ADDomain).NetBIOSName

# share -> @(modify groups), @(read groups)
$plan = [ordered]@{
  Public         = @(@('GG_AllStaff'),                 @())
  Finance        = @(@('GG_Finance'),                  @('GG_Management'))
  HumanResources = @(@('GG_HumanResources'),           @('GG_Management'))
  IT             = @(@('GG_IT'),                       @())
  Operations     = @(@('GG_Operations'),               @('GG_Management'))
  Management     = @(@('GG_Management'),               @())
  Projects       = @(@('GG_Projects', 'GG_IT'),        @('GG_AllStaff'))
  Archive        = @(@('GG_IT'),                       @('GG_Management'))
}

function Grant([System.Security.AccessControl.DirectorySecurity]$Acl, [string]$Who, [string]$Rights) {
  $rule = New-Object System.Security.AccessControl.FileSystemAccessRule($Who, $Rights, 'ContainerInherit,ObjectInherit', 'None', 'Allow')
  $Acl.AddAccessRule($rule)
}

foreach ($name in $plan.Keys) {
  $path = Join-Path $Root $name
  if (-not (Test-Path $path) -and $PSCmdlet.ShouldProcess($path, 'Create folder')) { New-Item -ItemType Directory -Path $path | Out-Null }
  if ($WhatIfPreference) { Write-Host "would configure $name"; continue }

  # NTFS: break inheritance, admins + SYSTEM full, department groups as planned
  $acl = Get-Acl $path
  $acl.SetAccessRuleProtection($true, $false)
  Grant $acl 'BUILTIN\Administrators' 'FullControl'
  Grant $acl 'NT AUTHORITY\SYSTEM' 'FullControl'
  foreach ($g in $plan[$name][0]) { Grant $acl "$nb\$g" 'Modify' }
  foreach ($g in $plan[$name][1]) { Grant $acl "$nb\$g" 'ReadAndExecute' }
  # SACL: audit success + failure for reads, writes, deletes, permission changes
  $audit = New-Object System.Security.AccessControl.FileSystemAuditRule('Everyone',
            'ReadData,WriteData,AppendData,Delete,ChangePermissions,TakeOwnership',
            'ContainerInherit,ObjectInherit', 'None', 'Success,Failure')
  $acl.AddAuditRule($audit)
  Set-Acl -Path $path -AclObject $acl

  if (-not (Get-SmbShare -Name $name -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name $name -Path $path -ChangeAccess 'NT AUTHORITY\Authenticated Users' -FolderEnumerationMode AccessBased | Out-Null
  }

  # Synthetic content — obviously fake, safe to show in screenshots
  $readme = Join-Path $path 'README-SYNTHETIC.txt'
  if (-not (Test-Path $readme)) {
    "SYNTHETIC TRAINING DATA - Northstar Industries is fictional. Share: $name. Created $(Get-Date -Format s)." | Set-Content $readme
    1..3 | ForEach-Object { "Fictional $name record $_ - no real person or organisation." | Set-Content (Join-Path $path ("{0}-sample-{1:00}.txt" -f $name.ToLower(), $_)) }
  }
  Write-Host "configured \\$env:COMPUTERNAME\$name"
}
