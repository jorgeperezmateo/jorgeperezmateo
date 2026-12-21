# Windows runner integration tests. Read-only host queries; no network probes or configuration changes.
# Run only on Windows. The script's optional report output is deliberately not requested.
Describe 'Windows system health integration' -Tag 'Integration' {
    BeforeAll {
        $script:systemScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'projects/windows-it-automation/scripts/Get-SystemHealth.ps1'
    }

    It 'Completes read-only diagnostics on a real Windows runner' -Skip:(-not $IsWindows -and $env:OS -ne 'Windows_NT') {
        $output = & $script:systemScript -MaxEvents 1 *>&1 | Out-String
        $output | Should -Match 'Windows IT Automation Toolkit'
        $output | Should -Match 'Sistema operativo'
        $output | Should -Match 'Unidades locales'
        $output | Should -Match 'Microsoft Defender'
        $output | Should -Match 'Eventos recientes'
        $output | Should -Match 'Diagnostico finalizado'
    }

    It 'Rejects an existing report path without overwriting its contents' -Skip:(-not $IsWindows -and $env:OS -ne 'Windows_NT') {
        $existing = Join-Path $TestDrive 'existing-report.txt'
        Set-Content -LiteralPath $existing -Value 'DO NOT OVERWRITE' -NoNewline
        { & $script:systemScript -MaxEvents 1 -ReportPath $existing *> $null } | Should -Throw '*ya existe*'
        (Get-Content -LiteralPath $existing -Raw) | Should -BeExactly 'DO NOT OVERWRITE'
    }
}
