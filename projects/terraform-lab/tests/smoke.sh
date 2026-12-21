#!/usr/bin/env bash
set -euo pipefail
# Run only in a clean, disposable CI checkout; no host credential mounts.
tf() {
  docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -e TF_IN_AUTOMATION=1 \
    --mount "type=bind,source=$PWD,target=/lab" -w /lab hashicorp/terraform:1.15.9 "$@"
}
compose() {
  docker compose -p "$LAB_PROJECT" -f generated/compose.json "$@"
}
cleanup() {
  if [[ -f generated/compose.json ]]; then
    compose down
  fi
}
trap cleanup EXIT
tf init -input=false
tf fmt -check
tf validate
set +e
tf plan -input=false -detailed-exitcode -out=initial.tfplan
rc=$?
set -e
test "$rc" -eq 2
tf apply -input=false initial.tfplan
tf plan -input=false -detailed-exitcode
echo "PASS: initial apply followed by zero changes"
compose config --quiet
compose up -d
verify() {
  local node="$1"
  for attempt in {1..20}; do
    if compose exec -T node1 wget -qO- "http://$node/" | grep -q "Nodo: $node"; then
      echo "PASS: $node HTTP content"
      return 0
    fi
    sleep 1
  done
  return 1
}
verify node1
verify node2
printf 'DRIFT\n' > generated/site/node1/index.html
set +e
tf plan -input=false -detailed-exitcode -out=repair.tfplan
rc=$?
set -e
test "$rc" -eq 2
grep -qx 'DRIFT' generated/site/node1/index.html
tf apply -input=false repair.tfplan
compose up -d --force-recreate
verify node1
verify node2
tf plan -input=false -detailed-exitcode
echo "PASS: file drift detected without write during plan, repaired on apply"
tf plan -input=false -var=node_count=3 -out=scale.tfplan
tf apply -input=false scale.tfplan
compose up -d
verify node1
verify node2
verify node3
tf plan -input=false -var=node_count=3 -detailed-exitcode
echo "PASS: scaled from 2 to 3 declared nodes, then no changes"
compose down
tf plan -destroy -input=false -var=node_count=3 -out=destroy.tfplan
tf apply -input=false destroy.tfplan
test ! -e generated/compose.json
test ! -e generated/site/node1/index.html
test ! -e generated/site/node2/index.html
test ! -e generated/site/node3/index.html
echo "PASS: Compose stopped and Terraform-managed files destroyed"
