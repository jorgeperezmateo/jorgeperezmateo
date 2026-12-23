<# 
.SYNOPSIS
Creates only fictional disabled users and unprivileged groups in a dedicated lab forest.
.DESCRIPTION
Without -Apply, only reads directory state and reports missing objects. Run only on a
disposable Windows Server DC named for the jpm-lab.test forest. No password is set.
#>
[CmdletBinding(SupportsShouldProcess)]
param([switch]$Apply)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
$domain = Get-ADDomain -Identity 'jpm-lab.test' -Server 'localhost'
if ($domain.DNSRoot -ne 'jpm-lab.test' -or $domain.DistinguishedName -ne 'DC=jpm-lab,DC=test' -or
    $domain.Forest -ne 'jpm-lab.test') { throw 'Unexpected lab domain. Stopping.' }
$computer = Get-CimInstance Win32_ComputerSystem
if ($computer.DomainRole -notin @(4,5) -or $computer.Domain -ne 'jpm-lab.test') {
    throw 'Run only on the dedicated domain controller of the disposable test forest.'
}
$server = $env:COMPUTERNAME + '.jpm-lab.test'
$base = $domain.DistinguishedName
$root = "OU=JPM-Lab,$base"
$usersOu = "OU=Users,$root"
$groupsOu = "OU=Groups,$root"
$groups = @('LAB-Helpdesk','LAB-Observability')
$users = @(
    @{Name='lab-ana'; Group='LAB-Helpdesk'},
    @{Name='lab-luis'; Group='LAB-Observability'},
    @{Name='lab-guest'; Group=$null}
)
# Use an exact fixed fixture, avoiding arbitrary DNs, privileges or credentials.
# Search the whole test domain for collisions before any writes.
foreach ($group in $groups) {
    $existing = @(Get-ADGroup -Filter "SamAccountName -eq '$group'" -Properties MemberOf -Server $server)
    if ($existing.Count -gt 1) { throw "Ambiguous group: $group" }
    if ($existing.Count -eq 1) {
        if ($existing[0].DistinguishedName -ne "CN=$group,$groupsOu" -or
            $existing[0].GroupScope -ne 'Global' -or $existing[0].GroupCategory -ne 'Security') {
            throw "Unexpected existing group: $group"
        }
        # Never populate a group nested in another group (including privileged groups).
        if (@($existing[0].MemberOf | Where-Object { $_ }).Count -gt 0) {
            throw "Existing group is nested: $group"
        }
        $expected = @($users | Where-Object Group -eq $group | ForEach-Object Name)
        foreach ($member in @(Get-ADGroupMember -Identity $group -Server $server)) {
            if ($member.objectClass -ne 'user' -or $member.SamAccountName -notin $expected -or
                $member.DistinguishedName -ne "CN=$($member.SamAccountName),$usersOu") {
                throw "Unexpected member in $group; investigate manually."
            }
        }
    }
}
foreach ($user in $users) {
    $name = $user.Name
    $existing = @(Get-ADUser -Filter "SamAccountName -eq '$name'" -Server $server)
    if ($existing.Count -gt 1) { throw "Ambiguous user: $name" }
    if ($existing.Count -eq 1) {
        if ($existing[0].DistinguishedName -ne "CN=$name,$usersOu" -or $existing[0].Enabled) {
            throw "Unexpected existing user: $name"
        }
        # Resolve the default domain group by well-known RID, not its localized display name.
        $permitted = @((Get-ADGroup -Identity "$($domain.DomainSID)-513" -Server $server).Name)
        if ($user.Group) { $permitted += $user.Group }
        foreach ($membership in @(Get-ADPrincipalGroupMembership -Identity $existing[0] -Server $server)) {
            if ($membership.Name -notin $permitted) { throw "Unexpected membership for $name" }
        }
    }
}
$changes = 0
foreach ($ou in @(@{Name='JPM-Lab'; Parent=$base}, @{Name='Users'; Parent=$root}, @{Name='Groups'; Parent=$root}, @{Name='Workstations'; Parent=$root})) {
    $dn = "OU=$($ou.Name),$($ou.Parent)"
    # Search by exact distinguished name without swallowing permission/network errors.
    $found = @(Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -Server $server)
    if ($found.Count -eq 0) {
        Write-Output "MISSING OU $dn"
        $changes++
        if ($Apply -and $PSCmdlet.ShouldProcess($dn,'Create lab OU')) {
            New-ADOrganizationalUnit -Name $ou.Name -Path $ou.Parent -ProtectedFromAccidentalDeletion $true -Server $server
        }
    }
}
foreach ($group in $groups) {
    if (@(Get-ADGroup -Filter "SamAccountName -eq '$group'" -Server $server).Count -eq 0) {
        Write-Output "MISSING GROUP $group"
        $changes++
        if ($Apply -and $PSCmdlet.ShouldProcess($group,'Create lab security group')) {
            New-ADGroup -Name $group -SamAccountName $group -GroupScope Global -GroupCategory Security -Path $groupsOu -Server $server
        }
    }
}
foreach ($user in $users) {
    $name = $user.Name
    if (@(Get-ADUser -Filter "SamAccountName -eq '$name'" -Server $server).Count -eq 0) {
        Write-Output "MISSING USER $name"
        $changes++
        if ($Apply -and $PSCmdlet.ShouldProcess($name,'Create disabled fictional user')) {
            New-ADUser -Name $name -SamAccountName $name -UserPrincipalName "$name@jpm-lab.test" -Path $usersOu -Enabled $false -Server $server
        }
    }
    if ($user.Group) {
        $group = $user.Group
        $existing = @(Get-ADGroup -Filter "SamAccountName -eq '$group'" -Server $server)
        $members = @()
        if ($existing.Count -eq 1) { $members = @(Get-ADGroupMember -Identity $group -Server $server) }
        if ($name -notin $members.SamAccountName) {
            Write-Output "MISSING MEMBERSHIP $name -> $group"
            $changes++
            if ($Apply -and $PSCmdlet.ShouldProcess($group,"Add fictional disabled user $name")) {
                Add-ADGroupMember -Identity $group -Members $name -Server $server
            }
        }
    }
}
Write-Output "Missing items or memberships at inspection: $changes"
if (-not $Apply) { Write-Output 'Read-only inspection; no changes requested.' }
