# Ubuntu 22.04 baseline hardening with Ansible

[Spanish procedure](README.md) · [Original lab](../README.en.md) · [Azure case](../../azure-sysadmin-lab/README.en.md)

Separate opt-in role for disposable Ubuntu 22.04 systemd guests, not the existing Docker nodes. Requires confirmed key authentication, non-root SSH on TCP 22 and a recovery console. Applies SSH drop-in, UFW deny incoming / allow outgoing with OpenSSH, and a systemd fail2ban sshd jail (1h, 10m, 3 retries). Tests `sshd -t` and global `sshd -T` before reload; restores the managed file on failure. Validates fail2ban configuration and jail status. Existing UFW rules are retained, and the role does not automatically test fresh SSH access or user-specific Match directives.

Follow the [Spanish reproduction and validation procedure](README.md). Install the pinned collections from the two upstream release commits (Galaxy API returned HTTP 503 in CI), edit a local inventory and verify key/host identity. The playbook rejects execution without three explicit confirmations. CI checks playbook syntax and this refusal path only. Functional VM testing, convergence on a second run, effective per-user SSH policy and a controlled ban test remain pending. No Azure resource or live host has been modified.
