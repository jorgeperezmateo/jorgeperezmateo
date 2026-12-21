BeforeAll {
    $repo = Split-Path -Parent $PSScriptRoot
    $scriptPaths = @(
        'projects/it-systems-lab/scripts/Test-NetworkHealth.ps1',
        'projects/windows-it-automation/scripts/Get-SystemHealth.ps1'
    )
}
Describe 'Repository PowerShell scripts' {
    It 'Contains <_>' -ForEach @(
        'projects/it-systems-lab/scripts/Test-NetworkHealth.ps1',
        'projects/windows-it-automation/scripts/Get-SystemHealth.ps1'
    ) {
        Join-Path $repo $_ | Should -Exist
    }
    It 'Parses <_> without errors' -ForEach @(
        'projects/it-systems-lab/scripts/Test-NetworkHealth.ps1',
        'projects/windows-it-automation/scripts/Get-SystemHealth.ps1'
    ) {
        $tokens = $null
        $parseErrors = $null
        $file = Join-Path $repo $_
        [System.Management.Automation.Language.Parser]::ParseFile($file, [ref]$tokens, [ref]$parseErrors) | Out-Null
        $parseErrors.Count | Should -Be 0
    }
}
Describe 'System Health report safeguards (static)' {
    It 'Exposes optional ReportPath parameter' {
        $file = Join-Path $repo 'projects/windows-it-automation/scripts/Get-SystemHealth.ps1'
        $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($file, [ref]$tokens, [ref]$errors)
        $names = @($ast.ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath })
        $names | Should -Contain 'ReportPath'
    }
}
