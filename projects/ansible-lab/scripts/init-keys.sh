#!/bin/sh
set -eu
umask 077
# Each project receives its own generated SSH identities. Never read host keys.
if [ -f /keys/controller/id_ed25519 ]; then
    test -s /keys/controller/known_hosts
    for node in web1 web2; do
        test -s "/keys/$node/host_ed25519"
        test -s "/keys/$node/authorized_keys"
    done
    exit 0
fi
ssh-keygen -q -t ed25519 -N '' -f /keys/controller/id_ed25519
for node in web1 web2; do
    ssh-keygen -q -t ed25519 -N '' -f "/keys/$node/host_ed25519"
    cp /keys/controller/id_ed25519.pub "/keys/$node/authorized_keys"
    chmod 755 "/keys/$node"
    chmod 644 "/keys/$node/authorized_keys"
    printf '%s %s\n' "$node" "$(cut -d ' ' -f 1-2 "/keys/$node/host_ed25519.pub")" >> /keys/controller/known_hosts
done
