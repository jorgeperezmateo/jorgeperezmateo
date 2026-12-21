#!/bin/sh
set -eu
export ANSIBLE_NOCOLOR=1
ansible-playbook site.yml --syntax-check
ansible web -m ansible.builtin.ping
ansible-playbook site.yml
python3 tests/verify_http.py
ansible-playbook site.yml > /tmp/ansible-recap
cat /tmp/ansible-recap
for node in web1 web2; do
    grep -Eq "^$node +:.*changed=0 .*unreachable=0 .*failed=0" /tmp/ansible-recap
done
echo 'PASS: second run changed=0 on both nodes'
ansible web1 -m ansible.builtin.copy -a 'content=DRIFT dest=/home/lab/site/index.html mode=0644'
python3 tests/verify_http.py drift
ansible-playbook site.yml --check --diff > /tmp/ansible-check
cat /tmp/ansible-check
grep -Eq '^web1 +:.*changed=1 .*unreachable=0 .*failed=0' /tmp/ansible-check
grep -Eq '^web2 +:.*changed=0 .*unreachable=0 .*failed=0' /tmp/ansible-check
python3 tests/verify_http.py drift
echo 'PASS: check mode detects drift without modifying the node'
ansible-playbook site.yml
python3 tests/verify_http.py
ansible-playbook site.yml > /tmp/ansible-final
cat /tmp/ansible-final
for node in web1 web2; do
    grep -Eq "^$node +:.*changed=0 .*unreachable=0 .*failed=0" /tmp/ansible-final
done
echo 'PASS: drift corrected; both nodes converge again'
