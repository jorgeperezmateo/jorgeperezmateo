BeforeAll {
    . (Join-Path $PSScriptRoot '../projects/windows-enterprise-lab/LabSafety.ps1')
}
Describe 'Enterprise lab host guard' {
    It 'accepts the exact fictional member file server' {
        $machine = [pscustomobject]@{Name='JPM-FS1'; Domain='jpm-lab.test'; PartOfDomain=$true; DomainRole=3}
        { Assert-LabHost -Computer $machine -ExpectedRole FileServer } | Should -Not -Throw
    }
    It 'accepts the exact fictional domain workstation' {
        $machine = [pscustomobject]@{Name='JPM-CL1'; Domain='jpm-lab.test'; PartOfDomain=$true; DomainRole=1}
        { Assert-LabHost -Computer $machine -ExpectedRole Client } | Should -Not -Throw
    }
    It 'rejects a corporate domain' {
        $machine = [pscustomobject]@{Name='JPM-FS1'; Domain='corp.example'; PartOfDomain=$true; DomainRole=3}
        { Assert-LabHost -Computer $machine -ExpectedRole FileServer } | Should -Throw
    }
    It 'rejects a domain controller even if named like the file server' {
        $machine = [pscustomobject]@{Name='JPM-FS1'; Domain='jpm-lab.test'; PartOfDomain=$true; DomainRole=5}
        { Assert-LabHost -Computer $machine -ExpectedRole FileServer } | Should -Throw
    }
    It 'rejects a nonmember machine and an unexpected client' {
        $machine = [pscustomobject]@{Name='JPM-FS1'; Domain='jpm-lab.test'; PartOfDomain=$false; DomainRole=3}
        { Assert-LabHost -Computer $machine -ExpectedRole FileServer } | Should -Throw
        $machine = [pscustomobject]@{Name='OTHER-PC'; Domain='jpm-lab.test'; PartOfDomain=$true; DomainRole=1}
        { Assert-LabHost -Computer $machine -ExpectedRole Client } | Should -Throw
    }
}
