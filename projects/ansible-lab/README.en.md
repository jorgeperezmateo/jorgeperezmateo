# Linux configuration management with Ansible

[Español: full technical procedure](README.md) · [Validation](README.md#estado-de-validación)

## Executive summary and objective
Manage consistent configuration across two Linux nodes using SSH and demonstrate idempotence and drift recovery.

## Architecture and implementation
An Ansible controller and two Linux containers on an internal Compose network, a reusable role, SSH inventory and deterministic Jinja2 template. Dedicated lab identities and strict host-key verification; no exposed ports or Docker socket mounted.

## Troubleshooting
An initialization error caused by CRLF working-tree line endings was resolved with lab-scoped LF attributes and build-time normalization. CI deliberately exercises CRLF as a regression test. A controlled drift test also changes node content, detects the deviation in check mode without writing and restores expected content through the playbook.

## Validation and evidence
Local and CI validation on 21 December 2026: both nodes returned HTTP 200, drift was detected without writing and the final run converged with `changed=0`. [Detailed results and incident](README.md#estado-de-validación).

## Reproduction, security and limitations
Use Docker with Linux containers and Compose; follow the [commands and shutdown procedure](README.md#requisitos-y-ejecución). This container lab does not model complete virtual machines, systemd or comprehensive production hardening. Drift correction is executed on demand, not by a resident agent.

## Optional systemd VM hardening extension

[Ubuntu 22.04 hardening role](hardening/README.en.md): SSH, UFW and fail2ban, separate from Compose. Explicit opt-in; syntax and refusal checks only; functional VM testing and idempotence pending. Existing container results do not validate this role.
