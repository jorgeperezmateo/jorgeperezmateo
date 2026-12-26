# Azure SysAdmin lab with Terraform

![Azure](https://img.shields.io/badge/Azure-cloud-0078D4) ![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA) ![Linux](https://img.shields.io/badge/Linux-Ubuntu-E95420) ![UFW](https://img.shields.io/badge/UFW-firewall-555555)

[Español: full technical case](README.md) · [English portfolio index](../../README.en.md)

## Executive summary

Personal Azure lab deployed in `belgiumcentral` to practice Linux administration, network segmentation, source-restricted SSH, Terraform/Azure CLI troubleshooting, and baseline operating system hardening. Final operator-reported status: deployment reconciled with no drift, manual SSH/UFW/fail2ban hardening completed, and all 11 state resources destroyed (10 Azure resources and one random suffix). The reconciled Terraform source is included.

## Architecture

| Layer | Reported configuration |
| --- | --- |
| Resource group | `<RESOURCE_GROUP>` in `belgiumcentral` |
| Network | `vnet-sysadmin-lab` (10.10.0.0/16), `snet-app` (10.10.1.0/24), `snet-mgmt` (10.10.2.0/24) |
| Security | NSG associated with app subnet; TCP 22 from authorized `<TU_IP_PUBLICA>/32`, then Deny-All-Inbound |
| NIC and public access | `nic-vm-linux-01`, configuration `internal`, standard public IP added later |
| Compute | Ubuntu 22.04 LTS Gen2 `vm-linux-lab-01`, Standard_B2als_v2; `sysadmin` belongs to `sudo` |
| Storage | `<STORAGE_ACCOUNT>`, Standard LRS, TLS 1.2; included in final state |

Resource identifiers and IP addresses are redacted; no subscription IDs, credentials or state are published.

## Incident post-mortem

| Symptom | Observed condition | Resolution / status |
| --- | --- | --- |
| Terraform timeout and 404 for static website properties | Storage reported Succeeded but provider read failed; root cause unconfirmed | Targeted compute/network operations with `-target`; storage temporarily detached, included in final state |
| SSH unavailable from workstation | NIC initially had only a private IP | Standard public IP associated with NIC configuration |
| ResourceNotFound and JSON parsing errors | Name/path mismatch and PowerShell parsing | Inventory checked with `az network nic list`; NIC configuration updated directly |
| Residual environments | Resource-group inventory needed verification | Only the current lab and NetworkWatcherRG were reported present |

## Host validation and initial hardening

Operator-reported observations: `apt update && apt upgrade` executed; `ss -tulpn` showed sshd listening on TCP 22 and expected services; approximately 27 GB free at 8% usage, 3.8 GiB RAM (3.3 GiB available), and `sudo` group membership. UFW active with default deny incoming / allow outgoing and OpenSSH permitted. The NSG restricts the SSH source; independent access-denial testing and full hardening are not documented.

## Reconciliation, hardening and teardown

- Added/imported `azurerm_public_ip.vm_pip` and linked it to the NIC; set `vm_agent_platform_updates_enabled = true`. Final plan: `No changes. Your infrastructure matches the configuration.`
- SSH drop-in: `PermitRootLogin no`, `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `MaxAuthTries 3`, `ClientAliveInterval 300`, `ClientAliveCountMax 2`. `sudo sshd -t` passed; SSH service active.
- fail2ban active, systemd backend, jail sshd, bantime 1h, findtime 10m, maxretry 3; journal filter `_SYSTEMD_UNIT=sshd.service + _COMM=sshd`.
- `terraform destroy`: 11 state resources destroyed; `az group exists --name <resource-group>`: false; `terraform state list`: empty.

Code review confirms 11 resource blocks. Runtime results are operator-reported; no independent cloud redeployment or effective SSH configuration/access or ban test is claimed. Verify `sshd -T`, a second key-authenticated session, and controlled fail2ban behavior on a disposable VM before automating.

## Reproduction and next steps

Use the [reconciled Terraform configuration](main.tf), [example variables](terraform.tfvars.example), and [Spanish reproduction guide](README.md). Original state, saved plans, actual variables and keys are excluded. Review the plan and costs before deploying on an authorized subscription. Next: validate the separate [SSH, UFW and fail2ban Ansible role](../ansible-lab/hardening/README.en.md) on an Ubuntu VM, including idempotence and access. Functional VM testing is pending.

> **Azure for Students costs:** new deployments may consume credit. `terraform destroy` covers resources in state; `az group delete` deletes the entire specified group. Verify scope, dependencies and final inventory. Previous teardown was reported complete; no new cloud actions were performed for this update.
