# Windows enterprise infrastructure — AD DS, DNS, GPO and recovery

[Español: full technical procedure](README.md) · [Validation record (Spanish)](validation.md)

## Executive summary and objective
Practice integrated Windows administration and service recovery in an isolated personal lab, validated on 23 December 2026.

## Architecture and implementation
- Three Hyper-V virtual machines on a private switch: domain controller/DNS, file server and Windows 11 client.
- 16 GiB initial assigned RAM (planning estimate on a 32 GiB host).
- AD DS with fictional users and groups, DNS A/SRV, workstation lock GPO, SMB and NTFS access control, and file recovery.

## Troubleshooting
A provisioning guard detected that the active hostname differed from the expected one. Restarting the VM applied the hostname and allowed provisioning without weakening the guard. A separate controlled outage disconnected only the file server NIC; SMB failed while LDAP remained available, then recovered after reconnection.

## Validation and evidence
- DNS A/SRV and TCP LDAP/SMB connectivity observed.
- GPO applied, 300-second timeout; effective lock reported by the operator.
- Three fictional identities exercised: write, read-only and denied access.
- Two restored files had matching SHA-256 hashes, reported by the operator; corrupted copy rejected.

[Detailed results and evidence boundaries](validation.md).

## Reproduction, security and limitations
Follow the [Spanish implementation runbook](README.md) using official licensed/evaluation media, an isolated virtual switch and fictional accounts. Offline CI checks the model and does not run the VMs. The file restore does not cover AD DS, ACLs or system state. No high availability, complete security audit or production deployment is claimed.
