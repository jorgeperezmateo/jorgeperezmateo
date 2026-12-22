#!/usr/bin/env bash
# CI-only disposable cluster, never uses ambient context.
set -euo pipefail
[[ "$GITHUB_ACTIONS" == "true" && "$RUNNER_OS" == "Linux" ]] || { echo "CI-only script"; exit 1; }
cluster="jpm-ci-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT"
config="$(mktemp)"
log="$(mktemp)"
pf=""
created=0
cleanup() {
  if [[ -n "$pf" ]]; then kill "$pf" 2>/dev/null || true; fi
  if [[ "$created" == 1 ]]; then kind delete cluster --name "$cluster" >/dev/null; fi
  rm -f "$config" "$log"
}
trap cleanup EXIT
if kind get clusters | grep -Fxq "$cluster"; then echo "Unexpected cluster exists"; exit 1; fi
created=1
kind create cluster --name "$cluster" --kubeconfig "$config" --wait 120s
k() { kubectl --kubeconfig "$config" --context "kind-$cluster" "$@"; }
ns=jpm-k8s-lab
k apply -f "$(dirname "$0")/manifest.json"
k -n "$ns" rollout status deployment/jpm-web --timeout=150s
test "$(k -n "$ns" get deployment jpm-web -o jsonpath='{.status.readyReplicas}')" = 2
k -n "$ns" port-forward --address 127.0.0.1 service/jpm-web 18080:8080 >"$log" 2>&1 &
pf=$!
http_ok=0
for attempt in $(seq 1 30); do
  if curl -fsS --max-time 2 http://127.0.0.1:18080/index.html | grep -Fq 'JPM Kubernetes lab'; then http_ok=1; break; fi
  sleep 1
done
test "$http_ok" = 1
kill "$pf" 2>/dev/null || true
wait "$pf" 2>/dev/null || true
pf=""
k -n "$ns" scale deployment/jpm-web --replicas=3
k -n "$ns" rollout status deployment/jpm-web --timeout=150s
test "$(k -n "$ns" get deployment jpm-web -o jsonpath='{.status.readyReplicas}')" = 3
victim="$(k -n "$ns" get pods -l app=jpm-web -o jsonpath='{.items[0].metadata.name}')"
k -n "$ns" delete pod "$victim" --wait=true --timeout=60s
for attempt in $(seq 1 60); do
  if [[ "$(k -n "$ns" get deployment jpm-web -o jsonpath='{.status.readyReplicas}')" == 3 ]] &&
    ! k -n "$ns" get pod "$victim" >/dev/null 2>&1; then break; fi
  sleep 2
done
test "$(k -n "$ns" get deployment jpm-web -o jsonpath='{.status.readyReplicas}')" = 3
k -n "$ns" set env deployment/jpm-web LAB_REVISION=v2
k -n "$ns" rollout status deployment/jpm-web --timeout=150s
test "$(k -n "$ns" get deployment jpm-web -o jsonpath='{.spec.template.spec.containers[0].env[?(@.name=="LAB_REVISION")].value}')" = v2
k -n "$ns" rollout undo deployment/jpm-web
k -n "$ns" rollout status deployment/jpm-web --timeout=150s
test -z "$(k -n "$ns" get deployment jpm-web -o jsonpath='{.spec.template.spec.containers[0].env[?(@.name=="LAB_REVISION")].value}')"
echo "PASS: initial deployment, HTTP, scale, replacement, rollout and rollback"
