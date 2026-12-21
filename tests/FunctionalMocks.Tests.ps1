# Functional tests: mock all host-dependent commands. Never probe a real network or host.
BeforeAll {
    $repo = Split-Path -Parent $PSScriptRoot
    $networkScript = Join-Path $repo 'projects/it-systems-lab/scripts/Test-NetworkHealth.ps1'
    $systemScript = Join-Path $repo 'projects/windows-it-automation/scripts/Get-SystemHealth.ps1'
}

Describe 'Network diagnostics with mocked dependencies' {
    BeforeEach {
        Mock Get-NetAdapter { @([pscustomobject]@{Name='MockNIC'; Status='Up'; ifIndex=7; InterfaceDescription='Test'; LinkSpeed='1 Gbps'}) }
        Mock Get-NetIPConfiguration { [pscustomobject]@{ IPv4Address=@([pscustomobject]@{IPAddress='192.0.2.10'}); IPv4DefaultGateway=@([pscustomobject]@{NextHop='192.0.2.1'}); DNSServer=[pscustomobject]@{ServerAddresses=@('192.0.2.53')} } }
        Mock Resolve-DnsName { [pscustomobject]@{Name='example.com'; Type='A'; IPAddress='192.0.2.20'; NameHost=$null} }
        Mock Test-Connection { $true }
        Mock Test-NetConnection { [pscustomobject]@{TcpTestSucceeded=$true} }
    }
    It 'Uses caller-provided DNS, address and port without real probes' {
        & $networkScript -DnsName 'example.com' -TestAddress '192.0.2.40' -TcpPort 8443
        Should -Invoke Resolve-DnsName -Times 1 -Exactly -ParameterFilter { $Name -eq 'example.com' }
        Should -Invoke Test-Connection -Times 1 -Exactly -ParameterFilter { $ComputerName -eq '192.0.2.40' -and $Count -eq 2 }
        Should -Invoke Test-NetConnection -Times 1 -Exactly -ParameterFilter { $ComputerName -eq 'example.com' -and $Port -eq 8443 }
    }
    It 'Continues after DNS failure without changing configuration' {
        Mock Resolve-DnsName { throw 'Synthetic DNS failure' }
        Mock Write-Warning {}
        & $networkScript
        Should -Invoke Write-Warning -Times 1 -ParameterFilter { $Message -match 'Synthetic DNS failure' }
        Should -Invoke Test-NetConnection -Times 1 -Exactly
    }
    It 'Rejects an invalid port before probing' {
        { & $networkScript -TcpPort 65536 } | Should -Throw
        Should -Invoke Test-NetConnection -Times 0
    }
}

Describe 'System health with mocked dependencies' {
    BeforeEach {
        Mock Get-CimInstance {
            if ($ClassName -eq 'Win32_OperatingSystem') {
                return [pscustomobject]@{Caption='Mock Windows';Version='10.0';BuildNumber='12345';LastBootUpTime=[datetime]'2026-01-01';TotalVisibleMemorySize=8388608}
            }
            return @([pscustomobject]@{DeviceID='C:';Size=10737418240;FreeSpace=5368709120})
        }
        Mock Get-Command { $null } -ParameterFilter { $Name -eq 'Get-MpComputerStatus' }
        Mock Get-WinEvent { @([pscustomobject]@{TimeCreated=[datetime]'2026-01-02';Id=42;LevelDisplayName='Warning';ProviderName='MockProvider'}) }
    }
    It 'Reads synthetic system information without writing a report' {
        Mock Write-Host {}
        & $systemScript -MaxEvents 3
        Should -Invoke Get-CimInstance -Times 1 -ParameterFilter { $ClassName -eq 'Win32_OperatingSystem' }
        Should -Invoke Get-WinEvent -Times 1 -ParameterFilter { $MaxEvents -eq 3 }
        Should -Invoke Write-Host -ParameterFilter { $Object -match 'Diagnostico finalizado' }
    }
    It 'Rejects invalid MaxEvents before querying events' {
        { & $systemScript -MaxEvents 101 } | Should -Throw
        Should -Invoke Get-WinEvent -Times 0
    }
}
