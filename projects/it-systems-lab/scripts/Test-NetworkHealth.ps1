<#
.SYNOPSIS
  Diagnostico básico de conectividad Windows sin cambios de configuración.
.DESCRIPTION
  Muestra adaptadores activos, configuración IP, resolución DNS y pruebas ICMP/TCP.
  No solicita credenciales ni escribe archivos.
.EXAMPLE
  .\Test-NetworkHealth.ps1 -DnsName example.com -TestAddress 1.1.1.1
#>
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()][string]$DnsName = 'example.com',
    [ValidateNotNullOrEmpty()][string]$TestAddress = '1.1.1.1',
    [ValidateRange(1,65535)][int]$TcpPort = 443
)

$ErrorActionPreference = 'Stop'
Write-Host '=== IT Systems Lab | Network Health ===' -ForegroundColor Cyan
Write-Host ('Fecha: {0}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Write-Host 'No se realizan cambios en el sistema.'

function Invoke-Check {
    param([string]$Name, [scriptblock]$Action)
    Write-Host ("`n--- {0} ---" -f $Name) -ForegroundColor Yellow
    try { & $Action }
    catch { Write-Warning ("{0}: {1}" -f $Name, $_.Exception.Message) }
}

Invoke-Check 'Adaptadores activos' {
    Get-NetAdapter | Where-Object Status -eq 'Up' |
        Select-Object Name, InterfaceDescription, LinkSpeed, Status | Format-Table -AutoSize
}
Invoke-Check 'Configuracion IP (adaptadores activos)' {
    $active = @(Get-NetAdapter | Where-Object Status -eq 'Up')
    foreach ($adapter in $active) {
        $config = Get-NetIPConfiguration -InterfaceIndex $adapter.ifIndex
        $ipv4 = @($config.IPv4Address | ForEach-Object IPAddress) -join ', '
        $gateway = @($config.IPv4DefaultGateway | ForEach-Object NextHop) -join ', '
        $dns = @($config.DNSServer.ServerAddresses) -join ', '
        [pscustomobject]@{
            Adapter = $adapter.Name
            IPv4 = $ipv4
            Gateway = $gateway
            DNS = $dns
        } | Format-List
    }
}
Invoke-Check 'Resolucion DNS' {
    Resolve-DnsName -Name $DnsName -ErrorAction Stop |
        Select-Object Name, Type, NameHost, IPAddress | Format-Table -AutoSize
}
Invoke-Check 'Prueba ICMP' {
    $ok = Test-Connection -ComputerName $TestAddress -Count 2 -Quiet -ErrorAction Stop
    Write-Host ("Respuesta ICMP de {0}: {1}" -f $TestAddress, $ok)
    if (-not $ok) { Write-Host 'ICMP puede estar filtrado; esto no confirma caída del destino.' }
}
Invoke-Check 'Prueba TCP' {
    $result = Test-NetConnection -ComputerName $DnsName -Port $TcpPort -WarningAction SilentlyContinue
    Write-Host ("TCP {0}:{1} accesible: {2}" -f $DnsName, $TcpPort, $result.TcpTestSucceeded)
}
Write-Host "`nDiagnostico finalizado. Revisa y anonimiza la salida antes de compartirla." -ForegroundColor Green
