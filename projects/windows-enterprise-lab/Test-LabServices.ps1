<#
.SYNOPSIS
Read-only DNS and TCP checks from the fictional client. No authentication or remediation.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'LabSafety.ps1')
Assert-LabHost -Computer (Get-CimInstance Win32_ComputerSystem) -ExpectedRole Client
$dns = '192.168.77.10'
$results = @()
foreach ($item in @(
    @{Name='jpm-dc1.jpm-lab.test'; Address='192.168.77.10'},
    @{Name='jpm-fs1.jpm-lab.test'; Address='192.168.77.20'}
)) {
    $answer = @(Resolve-DnsName -Name $item.Name -Type A -Server $dns -DnsOnly -NoHostsFile)
    $addresses = @($answer | Where-Object Type -eq A | ForEach-Object IPAddress)
    $results += [pscustomobject]@{ Check="DNS A $($item.Name)"; Passed=($addresses.Count -eq 1 -and $addresses[0] -eq $item.Address) }
}
$srv = @(Resolve-DnsName -Name '_ldap._tcp.dc._msdcs.jpm-lab.test' -Type SRV -Server $dns -DnsOnly -NoHostsFile)
$targets = @($srv | Where-Object Type -eq SRV | ForEach-Object { $_.NameTarget.TrimEnd('.') })
$results += [pscustomobject]@{ Check='AD DC discovery SRV'; Passed=($targets.Count -eq 1 -and $targets[0] -eq 'jpm-dc1.jpm-lab.test') }
foreach ($endpoint in @(
    @{Name='LDAP TCP'; IP='192.168.77.10'; Port=389},
    @{Name='SMB TCP'; IP='192.168.77.20'; Port=445}
)) {
    $reachable = Test-NetConnection -ComputerName $endpoint.IP -Port $endpoint.Port -InformationLevel Quiet -WarningAction SilentlyContinue
    $results += [pscustomobject]@{ Check=$endpoint.Name; Passed=[bool]$reachable }
}
$results | Format-Table -AutoSize
if (@($results | Where-Object { -not $_.Passed }).Count -gt 0) { throw 'One or more lab probes failed.' }
Write-Output 'Network checks passed; this does not establish authentication, GPO or effective SMB access.'
