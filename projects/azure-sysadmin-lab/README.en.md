# Azure SysAdmin lab with Terraform

![Azure](https://img.shields.io/badge/Azure-cloud-0078D4) ![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA) ![Linux](https://img.shields.io/badge/Linux-Ubuntu-E95420) ![UFW](https://img.shields.io/badge/UFW-firewall-555555)

[Español: full technical case](README.md) · [English portfolio index](../../README.en.md)

## Executive summary

Personal Azure lab deployed in `belgiumcentral` to practice Linux administration, network segmentation, source-restricted SSH, Terraform/Azure CLI troubleshooting, and baseline operating system hardening. The storage account remains temporarily detached from Terraform state.

## Architecture

| Layer | Reported configuration |
| --- | --- |
| Resource group | `<RESOURCE_GROUP>` in `belgiumcentral` |
| Network | `vnet-sysadmin-lab`, `snet-mgmt`, `snet-app` |
| Security | NSG restricts TCP 22 to authorized `<TU_IP_PUBLICA>` |
| NIC and public access | `nic-vm-linux-01`, configuration `internal`, standard public IP added later |
| Compute | Ubuntu `vm-linux-lab-01`; `sysadmin` belongs to `sudo` |
| Storage | `<STORAGE_ACCOUNT>`, deployed but temporarily outside Terraform state |

Resource identifiers and IP addresses are redacted; no subscription IDs, credentials or state are published.

## Incident post-mortem

| Symptom | Observed condition | Resolution / status |
| --- | --- | --- |
| Terraform timeout and 404 for static website properties | Storage reported Succeeded but provider read failed; root cause unconfirmed | Targeted compute/network operations with `-target`; storage reconciliation pending |
| SSH unavailable from workstation | NIC initially had only a private IP | Standard public IP associated with NIC configuration |
| ResourceNotFound and JSON parsing errors | Name/path mismatch and PowerShell parsing | Inventory checked with `az network nic list`; NIC configuration updated directly |
| Residual environments | Resource-group inventory needed verification | Only the current lab and NetworkWatcherRG were reported present |

## Host validation and initial hardening

Operator-reported observations: `apt update && apt upgrade` executed; `ss -tulpn` showed sshd listening on TCP 22 and expected services; approximately 27 GB free at 8% usage, 3.8 GiB RAM (3.3 GiB available), and `sudo` group membership. UFW active with default deny incoming / allow outgoing and OpenSSH permitted. The NSG restricts the SSH source; independent access-denial testing and full hardening are not documented.

## Reproduction and next steps

The original Terraform files and state were not provided for publication. Refer to the [full case and reproduction outline](README.md), recover the original configuration, review the plan, inventory and NIC association, and reconcile manual changes. Investigate the storage error; automate SSH hardening (`PermitRootLogin no`, `PasswordAuthentication no`, `fail2ban`) and monitoring with Ansible. These are future steps, not completed tasks.

> **Azure for Students costs:** monitor consumption and clean up the lab when done. `terraform destroy` covers resources managed by the state; manually created or detached resources may remain. `az group delete` deletes the specified resource group and all its resources. Verify scope, dependencies and final inventory before/after any cleanup; final cleanup is not documented as executed.
