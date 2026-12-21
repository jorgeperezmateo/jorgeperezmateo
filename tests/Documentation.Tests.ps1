BeforeAll {
    $repoRoot = Split-Path -Parent $PSScriptRoot
    $demos = @(
        'projects/windows-it-automation/docs/demo-report.md',
        'projects/it-systems-lab/docs/demo-scenario.md'
    )
}

Describe 'Portfolio demonstration documentation' {
    It 'Includes the demonstration file <_>' -ForEach @(
        'projects/windows-it-automation/docs/demo-report.md',
        'projects/it-systems-lab/docs/demo-scenario.md'
    ) {
        Join-Path $repoRoot $_ | Should -Exist
    }

    It 'Clearly identifies synthetic Windows evidence' {
        $text = Get-Content -LiteralPath (Join-Path $repoRoot 'projects/windows-it-automation/docs/demo-report.md') -Raw
        $text | Should -Match 'Salida sintética'
        $text | Should -Match 'validación funcional en Windows pendiente'
        $text | Should -Match 'Error y Warning|Error \(2\) y Warning \(3\)'
    }

    It 'Clearly identifies hypothetical network evidence' {
        $text = Get-Content -LiteralPath (Join-Path $repoRoot 'projects/it-systems-lab/docs/demo-scenario.md') -Raw
        $text | Should -Match 'Laboratorio hipotético'
        $text | Should -Match 'pendiente de ejecutar'
        $text | Should -Match '192\.0\.2\.'
    }

    It 'Links both demonstrations from their project READMEs' {
        $windows = Get-Content -LiteralPath (Join-Path $repoRoot 'projects/windows-it-automation/README.md') -Raw
        $network = Get-Content -LiteralPath (Join-Path $repoRoot 'projects/it-systems-lab/README.md') -Raw
        $windows | Should -Match 'docs/demo-report\.md'
        $network | Should -Match 'docs/demo-scenario\.md'
    }
}
