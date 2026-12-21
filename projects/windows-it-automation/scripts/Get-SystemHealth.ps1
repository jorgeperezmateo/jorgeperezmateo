<#
.SYNOPSIS
  Diagnostico basico de Windows sin modificaciones del sistema.
.DESCRIPTION
  Comprueba SO, discos locales, estado de Defender y eventos recientes.
  Solo escribe un informe si se especifica -ReportPath.
.EXAMPLE
  .\Get-SystemHealth.ps1
.EXAMPLE
  .\Get-SystemHealth.ps1 -ReportPath "$env:USERPROFILE\Desktop\system-health.txt"
#>
[CmdletBinding()]
param(
    [string]$ReportPath,
    [ValidateRange(1,100)][int]$MaxEvents = 10
)

$ErrorActionPreference = 'Stop'
$lines = [System.Collections.Generic.List[string]]::new()

function Add-Line {
    param([AllowEmptyString()][string]$Text = '')
    $lines.Add($Text)
    Write-Host $Text
}
function Invoke-Section {
    param([string]$Title, [scriptblock]$Action)
    Add-Line ''
    Add-Line ('=== ' + $Title + ' ===')
    try {
        $items = @(& $Action)
        if ($items.Count -eq 0) { Add-Line 'Sin datos disponibles.' }
        foreach ($item in $items) {
            if ($null -ne $item) { Add-Line ([string]$item) }
        }
    }
    catch {
        Add-Line ('Consulta no disponible: ' + $_.Exception.Message)
    }
}

Add-Line 'Windows IT Automation Toolkit | System Health v0.1'
Add-Line ('Fecha local: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Add-Line 'Modo: solo diagnostico, sin cambios de configuracion.'

Invoke-Section 'Sistema operativo' {
    $os = Get-CimInstance Win32_OperatingSystem
    'Windows: ' + $os.Caption
    'Version: ' + $os.Version
    'Compilacion: ' + $os.BuildNumber
    'Ultimo arranque: ' + $os.LastBootUpTime
    'RAM total (GB): ' + [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
}

Invoke-Section 'Unidades locales' {
    $disks = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3')
    foreach ($disk in $disks) {
        if ($null -eq $disk.Size -or $disk.Size -le 0) { continue }
        $total = [math]::Round($disk.Size / 1GB, 2)
        $free = [math]::Round($disk.FreeSpace / 1GB, 2)
        $percent = [math]::Round(($disk.FreeSpace / $disk.Size) * 100, 1)
        '{0} Total: {1} GB | Libre: {2} GB ({3}%)' -f $disk.DeviceID, $total, $free, $percent
    }
}

Invoke-Section 'Microsoft Defender' {
    if (-not (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue)) {
        'Comando de Defender no disponible en este equipo.'
    } else {
        $mp = Get-MpComputerStatus
        'Antivirus habilitado: ' + $mp.AntivirusEnabled
        'Proteccion en tiempo real: ' + $mp.RealTimeProtectionEnabled
        'Antivirus actualizado: ' + $mp.AntivirusSignatureLastUpdated
        'Motor: ' + $mp.AMEngineVersion
    }
}

Invoke-Section 'Eventos recientes del sistema (Warning / Error)' {
    $events = @(Get-WinEvent -FilterHashtable @{ LogName='System'; Level=2,3; StartTime=(Get-Date).AddDays(-7) } -MaxEvents $MaxEvents -ErrorAction Stop)
    foreach ($event in $events) {
        '{0} | ID {1} | {2} | {3}' -f $event.TimeCreated.ToString('yyyy-MM-dd HH:mm'), $event.Id, $event.LevelDisplayName, $event.ProviderName
    }
}

if ($PSBoundParameters.ContainsKey('ReportPath')) {
    if ([string]::IsNullOrWhiteSpace($ReportPath)) {
        throw 'ReportPath no puede estar vacio.'
    }
    $target = [System.IO.Path]::GetFullPath($ReportPath)
    if (Test-Path -LiteralPath $target) {
        throw 'El informe ya existe. Usa una ruta nueva para evitar sobrescribirlo.'
    }
    $parent = Split-Path -Parent $target
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
        throw 'La carpeta de destino no existe.'
    }
    [System.IO.File]::WriteAllLines($target, $lines.ToArray(), [System.Text.UTF8Encoding]::new($true))
    Write-Host ('Informe guardado en: ' + $target)
}
Write-Host 'Diagnostico finalizado.'
