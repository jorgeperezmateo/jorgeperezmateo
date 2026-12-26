# JPM IT Lab — Cloud endpoint management with Microsoft Intune and Entra ID (Hyper-V)

## SysAdmin project at a glance

**Objective:** centralized endpoint administration in a dedicated personal pilot.

**Architecture and implementation:** Windows 11 Hyper-V VM, cloud-only Entra join, manual MDM enrollment, scoped compliance/configuration and application deployment.

**Troubleshooting and evidence:** error `0x80072ee7`; DHCP/DNS diagnosis reported by the operator, later portal synchronization observed. See [incident](#incident-mdm-synchronization-error-0x80072ee7).

**Validation:** 300-second lock configuration, PowerToys installation and restored communication. **Limits:** no independent root-cause verification; automatic enrollment, Conditional Access and hybrid identity remain pending. Only authorized lab accounts and pilot scopes should be used.


[Versión en español](README.md) · [Related identity lab](../identity-access-lab/)

**Documentation and verification date:** 25 December 2026. **Scope:** personal non-production lab. **Status:** functional pilot; restored communication observed in the administration portal.

## Executive summary and architecture

A Windows 11 endpoint running in a dedicated Hyper-V VM was joined to Microsoft Entra ID and manually enrolled in Microsoft Intune. The lab covers modern workplace administration, targeted compliance and configuration profiles, application distribution, and structured troubleshooting of an actual lab MDM synchronization incident.

| Component | Design |
| --- | --- |
| Hypervisor | Hyper-V on a local Windows host |
| Endpoint | One Windows 11 VM, cloud-only Entra join, no AD DS membership |
| Identity | Fictitious non-administrative user in a dedicated lab environment |
| Management | Intune MDM and Intune Management Extension (IME) for supported workloads |
| Network | Virtual switch, DHCP, DNS and outbound HTTPS; separate from the previous private AD DS lab |
| Scope | Dedicated pilot user and device groups; no global assignments |

See the [Spanish architecture diagram](README.md#arquitectura).

## Implementation

- Install Windows 11 on a separate VM and join Entra during initial setup.
- After automatic MDM discovery failed, enroll manually using Microsoft's public enrollment endpoint. Automatic enrollment was not demonstrated.
- Confirm the managed device, recent communication and pilot group membership before assignments.
- Evaluate firewall and Secure Boot using a Windows compliance profile; compliance evaluation does not enable these controls by itself.
- Deploy a Settings Catalog interactive logon inactivity limit of 300 seconds; observe locking after five minutes.
- Distribute Microsoft PowerToys through Microsoft Store (new), Required for the pilot device group; confirm installation in Intune and automatic launch locally.

## Incident: MDM synchronization error 0x80072ee7

On 25 December at 20:39, the operator reported error `0x80072ee7` when requesting sync from Windows Settings. Microsoft identifies it as `ERROR_INTERNET_NAME_NOT_RESOLVED` (12007). The code denotes a name-resolution problem, not necessarily a DHCP fault.

The reported local diagnosis was a lost DHCP lease on the virtual adapter, preventing DNS connectivity. The response prioritized local IP configuration and resolution of the public management hostname `r.manage.microsoft.com`, before investigating proxy, firewall or certificates.

Reported recovery procedure: DHCP renewal, DNS cache flush and name-resolution check. These commands illustrate the process; raw output must not be published.

```powershell
# On the lab VM only, via local console, with appropriate permissions.
ipconfig /all
nslookup r.manage.microsoft.com
# If DHCP trouble is confirmed, these may temporarily interrupt connectivity.
ipconfig /release
ipconfig /renew
ipconfig /flushdns
nslookup r.manage.microsoft.com
# Recommended additional check; not captured in the original incident:
Test-NetConnection r.manage.microsoft.com -Port 443
```

If DNS works but HTTPS fails, check routing, proxy, filtering and official network requirements without disabling protection. If connectivity works but MDM still fails, inspect DeviceManagement-Enterprise-Diagnostics-Provider events and the relevant IME logs. Do not start by unenrolling or wiping the endpoint.

**Observed recovery:** portal last sync was 25 December 2026 at 20:40, after the reported 20:39 error. The endpoint was managed, corporate-owned in the portal and compliant. This supports restored communication, not an exact recovery duration or independently proven causal mechanism.

## Evidence and limitations

| Check | Result | Source |
| --- | --- | --- |
| Entra cloud-only join | AzureAdJoined YES, DomainJoined NO, AzureAdPrt YES | Operator-reported local check, 24 Dec |
| Manual MDM enrollment | Managed VM | Intune portal and Windows Settings, 24 Dec |
| Compliance | Two compliant profiles, including the pilot | Portal reviewed 25 Dec; profile contacts from 24 Dec |
| Inactivity lock | Successful configuration report; five-minute lock observed | Portal and local check, 24 Dec |
| PowerToys | Required, Installed; automatic launch observed | Portal and local check |
| Recovery | Last sync 25 Dec, 20:40 | Portal, after reported error |
| DHCP/DNS root cause and IME | Operator-reported diagnosis and EnforcementCompleted | No independent original log extract |

Windows Settings > Accounts > Access work or school > Info provides sync and advanced MDM report creation. The report is typically available at `C:\Users\Public\Documents\MDMDiagnostics\MDMDiagReport.html`. Use `dsregcmd /status` for join and authentication flags; MDM URLs do not prove enrollment. The reported IME state does not establish that IME applied native MDM settings; these are verified through the applicable configuration report and observed behavior.

No private email addresses, internal device/group names, identifiers, private IP or MAC addresses, billing data, raw diagnostics or screenshots are included. Original local logs were not independently inspected. Remaining work includes per-setting local audit, controlled offboarding, update ring, automatic enrollment, Conditional Access and hybrid identity. Repository CI does not certify tenant configuration or real device behavior.

## Skills and references

Hyper-V, Windows 11, Entra ID, Intune MDM, application deployment, endpoint compliance, DHCP/DNS troubleshooting and technical documentation.

- [Microsoft Learn: error 0x80072ee7](https://learn.microsoft.com/en-us/defender-endpoint/security-intelligence-update-tshoot)
- [Microsoft Learn: Intune Management Extension](https://learn.microsoft.com/en-us/intune/device-management/tools/management-extension-windows)
- [Microsoft Learn: dsregcmd diagnostics](https://learn.microsoft.com/en-us/entra/identity/devices/troubleshoot-device-dsregcmd)
- [Related pilot runbook and hybrid scope](../identity-access-lab/intune-hybrid-runbook.md)
