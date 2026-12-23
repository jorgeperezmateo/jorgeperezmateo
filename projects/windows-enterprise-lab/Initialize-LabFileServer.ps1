<#
.SYNOPSIS
Inspects or creates one fictional SMB share on the dedicated JPM-FS1 lab VM.
.DESCRIPTION
Default is read-only. -Apply is required for creation and -WhatIf is supported.
Never use on the host or a corporate machine. Existing/partial/drifted state is
never overwritten or removed. Snapshot the isolated VM first.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
param([switch]$Apply)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'LabSafety.ps1')
Assert-LabHost -Computer (Get-CimInstance Win32_ComputerSystem) -ExpectedRole FileServer
$folder = 'C:\JPM-Lab-TeamData'
$shareName = 'JPM-TeamData'

# SID-based NTFS rights; translate to localized names for SMB access.
function Get-AccountName {
    param([string]$Sid)
    ([System.Security.Principal.SecurityIdentifier]::new($Sid)).Translate([System.Security.Principal.NTAccount]).Value
}
function Get-AccountSid {
    param([string]$Account)
    ([System.Security.Principal.NTAccount]::new($Account)).Translate([System.Security.Principal.SecurityIdentifier]).Value
}
$admin = Get-AccountName 'S-1-5-32-544'
$helpdesk = 'JPM-LAB\LAB-Helpdesk'
$observability = 'JPM-LAB\LAB-Observability'
$helpdeskSid = Get-AccountSid $helpdesk
$observabilitySid = Get-AccountSid $observability
if ($helpdeskSid -eq $observabilitySid -or $helpdeskSid -notmatch '^S-1-5-21-' -or
    $observabilitySid -notmatch '^S-1-5-21-') { throw 'Unexpected group SID.' }

$desired = [System.Security.AccessControl.DirectorySecurity]::new()
$desired.SetAccessRuleProtection($true, $false)
$inheritance = [System.Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit'
$rules = @(
    @{ Sid='S-1-5-18'; Rights='FullControl' },
    @{ Sid='S-1-5-32-544'; Rights='FullControl' },
    @{ Sid=$helpdeskSid; Rights='Modify' },
    @{ Sid=$observabilitySid; Rights='ReadAndExecute' }
)
foreach ($rule in $rules) {
    $entry = [System.Security.AccessControl.FileSystemAccessRule]::new(
        [System.Security.Principal.SecurityIdentifier]::new($rule.Sid),
        [System.Security.AccessControl.FileSystemRights]$rule.Rights,
        $inheritance, [System.Security.AccessControl.PropagationFlags]::None,
        [System.Security.AccessControl.AccessControlType]::Allow)
    $desired.AddAccessRule($entry)
}

function Get-AclFingerprint {
    param([System.Security.AccessControl.DirectorySecurity]$Acl)
    @($Acl.GetAccessRules($true, $true, [System.Security.Principal.SecurityIdentifier]) |
        ForEach-Object {
            '{0}|{1}|{2}|{3}|{4}|{5}' -f $_.IdentityReference.Value,
                [int]$_.FileSystemRights, $_.InheritanceFlags, $_.PropagationFlags,
                $_.AccessControlType, $_.IsInherited
        } | Sort-Object)
}
function Assert-LabShare {
    $item = Get-Item -LiteralPath $folder -Force
    if (-not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Unexpected file or reparse point at the lab path.'
    }
    $acl = Get-Acl -LiteralPath $folder
    if (-not $acl.AreAccessRulesProtected -or
        ((Get-AclFingerprint $acl) -join ';') -ne ((Get-AclFingerprint $desired) -join ';')) {
        throw 'Root NTFS ACL differs from the intended rules. Inspect manually; no repairs.'
    }
    $actual = @(Get-SmbShare | Where-Object Name -eq $shareName)
    if ($actual.Count -ne 1 -or $actual[0].Path -ne $folder -or
        -not $actual[0].EncryptData -or $actual[0].FolderEnumerationMode -ne 'AccessBased') {
        throw 'SMB share settings differ from the intended settings.'
    }
    $expectedAccess = @(
        'S-1-5-32-544|Allow|Full'
        "$helpdeskSid|Allow|Change"
        "$observabilitySid|Allow|Read"
    ) | Sort-Object
    $actualAccess = @(Get-SmbShareAccess -Name $shareName | ForEach-Object {
        '{0}|{1}|{2}' -f (Get-AccountSid $_.AccountName), $_.AccessControlType, $_.AccessRight
    } | Sort-Object)
    if (($actualAccess -join ';') -ne ($expectedAccess -join ';')) {
        throw 'SMB share ACL differs from the intended rules. Inspect manually; no repairs.'
    }
    Write-Output 'PASS: root NTFS and SMB share configuration matches the intended state.'
    Write-Output 'Effective user access and descendant ACLs require separate interactive tests.'
}

$folderExists = Test-Path -LiteralPath $folder
$shares = @(Get-SmbShare | Where-Object Name -eq $shareName)
if ($folderExists -and $shares.Count -eq 1) {
    Assert-LabShare
    return
}
if ($folderExists -or $shares.Count -gt 0) {
    throw 'Partial or conflicting state. Do not overwrite or delete; inspect or restore snapshot.'
}
Write-Output "MISSING: $folder and $shareName"
if (-not $Apply) {
    Write-Output 'Read-only inspection. No changes requested.'
    return
}
if ($PSCmdlet.ShouldProcess($folder, 'Create isolated lab directory, NTFS ACL and encrypted SMB share')) {
    # Never use Force or modify an existing directory/share. A partial failure requires inspection.
    New-Item -Path $folder -ItemType Directory | Out-Null
    Set-Acl -LiteralPath $folder -AclObject $desired
    $shareParameters = @{
        Name=$shareName; Path=$folder; FullAccess=$admin; ChangeAccess=$helpdesk
        ReadAccess=$observability; EncryptData=$true; FolderEnumerationMode='AccessBased'
        Confirm=$false
    }
    New-SmbShare @shareParameters | Out-Null
    Assert-LabShare
}
