# Pure guard used by the lab scripts; does not query or change the machine.
function Assert-LabHost {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [object]$Computer,
        [Parameter(Mandatory)] [ValidateSet('FileServer','Client')] [string]$ExpectedRole
    )
    $expectedName = if ($ExpectedRole -eq 'FileServer') { 'JPM-FS1' } else { 'JPM-CL1' }
    $expectedDomainRole = if ($ExpectedRole -eq 'FileServer') { 3 } else { 1 }
    if ($Computer.Name -ne $expectedName -or $Computer.Domain -ne 'jpm-lab.test' -or
        -not $Computer.PartOfDomain -or $Computer.DomainRole -ne $expectedDomainRole) {
        throw 'Not the expected disposable lab member machine. No changes made.'
    }
}
