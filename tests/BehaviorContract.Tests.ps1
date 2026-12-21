BeforeAll {
    $root = Split-Path -Parent $PSScriptRoot
    $healthPath = Join-Path $root 'projects/windows-it-automation/scripts/Get-SystemHealth.ps1'
    $networkPath = Join-Path $root 'projects/it-systems-lab/scripts/Test-NetworkHealth.ps1'
    function Read-ScriptAst {
        param([string]$Path)
        $tokens = $null
        $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
        if ($errors.Count -gt 0) { throw "PowerShell parse errors: $Path" }
        return $ast
    }
}
Describe 'Windows health script safety contract' {
    BeforeAll { $ast = Read-ScriptAst $healthPath }
    It 'Requires explicit ReportPath before writing a report' {
        $text = Get-Content -LiteralPath $healthPath -Raw
        $text | Should -Match "\$PSBoundParameters\.ContainsKey\('ReportPath'\)"
    }
    It 'Rejects overwriting existing reports' {
        $text = Get-Content -LiteralPath $healthPath -Raw
        $text | Should -Match 'Test-Path -LiteralPath \$target'
        $text | Should -Match 'El informe ya existe'
    }
    It 'Limits MaxEvents to 1 through 100' {
        $param = @($ast.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq 'MaxEvents' })
        $param.Count | Should -Be 1
        $param[0].Extent.Text | Should -Match 'ValidateRange\(1,100\)'
    }
    It 'Only queries warning and error events' {
        $text = Get-Content -LiteralPath $healthPath -Raw
        $text | Should -Match 'Level=2,3'
    }
}
Describe 'Network diagnostics safety contract' {
    BeforeAll { $ast = Read-ScriptAst $networkPath }
    It 'Limits TcpPort to the valid range' {
        $param = @($ast.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq 'TcpPort' })
        $param.Count | Should -Be 1
        $param[0].Extent.Text | Should -Match 'ValidateRange\(1,65535\)'
    }
    It 'Uses read-only network inspection and connectivity commands' {
        $commands = @($ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ })
        foreach ($expected in @('Get-NetAdapter','Get-NetIPConfiguration','Resolve-DnsName','Test-Connection','Test-NetConnection')) {
            $commands | Should -Contain $expected
        }
        foreach ($command in $commands) {
            $command | Should -Not -Match '^(Set|Remove|Disable|Enable|Restart|Stop|New)-'
        }
    }
}
