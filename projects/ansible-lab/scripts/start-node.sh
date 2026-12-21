#!/bin/sh
set -eu
# HTTP is served by the unprivileged user, on the private Compose network.
runuser -u lab -- python3 -m http.server 8080 --bind 0.0.0.0 --directory /home/lab/site &
exec /usr/sbin/sshd -D -e -f /etc/ssh/lab_sshd_config
