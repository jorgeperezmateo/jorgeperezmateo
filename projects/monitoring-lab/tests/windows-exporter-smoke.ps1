# Disposable Windows runner only; verify the upstream binary before executing.
$ErrorActionPreference = 'Stop'
$exporter = Join-Path $env:RUNNER_TEMP 'windows-exporter-lab.exe'
$expected = 'E2F758A1F5A320986AECC80ACBE8AE29E7CFD6C177D41C431BA48BB2CC9FA04F'
Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/prometheus-community/windows_exporter/releases/download/v0.32.2/windows_exporter-0.32.2-amd64.exe' -OutFile $exporter
if ((Get-FileHash -LiteralPath $exporter -Algorithm SHA256).Hash -ne $expected) {
    throw 'Windows Exporter SHA256 mismatch'
}
$process = Start-Process -FilePath $exporter -ArgumentList '--web.listen-address=127.0.0.1:19182','--collectors.enabled=cpu,memory,logical_disk,net,system' -PassThru
try {
    $ready = $false
    for ($i = 0; $i -lt 30; $i++) {
        try {
            $health = Invoke-RestMethod -Uri 'http://127.0.0.1:19182/health' -TimeoutSec 3
            if ($health.status -eq 'ok') { $ready = $true; break }
        } catch { Start-Sleep -Seconds 2 }
    }
    if (-not $ready) { throw 'Exporter health did not become ready' }
    $data = (Invoke-WebRequest -UseBasicParsing -Uri 'http://127.0.0.1:19182/metrics' -TimeoutSec 30).Content
    $dashboard = Get-Content -Raw (Join-Path $PSScriptRoot '../grafana/dashboards/windows.json') | ConvertFrom-Json
    $required = @($dashboard.panels.targets.expr | ForEach-Object {
        [regex]::Matches($_, '\bwindows_[a-z0-9_]+\b') | ForEach-Object Value
    } | Sort-Object -Unique)
    if ($required.Count -lt 10) { throw 'Expected Windows dashboard metrics were not found' }
    foreach ($metric in $required) {
        $pattern = '(?m)^' + [regex]::Escape($metric) + '(?:\{|\s)'
        if ($data -notmatch $pattern) { throw "Required metric missing: $metric" }
        Write-Host "PASS metric: $metric"
    }
    Write-Host 'PASS Windows exporter endpoint and dashboard metric contract'
} finally {
    if (-not $process.HasExited) { Stop-Process -Id $process.Id }
}
