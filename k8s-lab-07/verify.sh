#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab07
echo "Lab 07 verification"
eq "slow-app is Ready" "Add a startupProbe to slow-app and re-create the pod" true "$(kubectl get pod slow-app -n $NS -o jsonpath='{.status.containerStatuses[0].ready}' 2>/dev/null)"
eq "slow-app has 0 restarts" "Delete and re-apply the fixed pod so the counter is fresh" 0 "$(kubectl get pod slow-app -n $NS -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null)"
check "slow-app has a startupProbe" "Add startupProbe (httpGet /healthz:8080, failureThreshold ~30)" test -n "$(kubectl get pod slow-app -n $NS -o jsonpath='{.spec.containers[0].startupProbe}' 2>/dev/null)"
check "pod gated is Ready (touch /tmp/ready)" "kubectl exec -n lab07 gated -- touch /tmp/ready" bash -c "[ \"\$(kubectl get pod gated -n $NS -o jsonpath='{.status.containerStatuses[0].ready}')\" = true ]"
eq "gated has 0 restarts (readiness never restarts)" "Readiness doesn't restart; did you add a liveness probe by mistake?" 0 "$(kubectl get pod gated -n $NS -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null)"
LIVE=$(kubectl get deploy frontend -n $NS -o jsonpath='{.spec.template.spec.containers[0].livenessProbe}' 2>/dev/null)
READY=$(kubectl get deploy frontend -n $NS -o jsonpath='{.spec.template.spec.containers[0].readinessProbe}' 2>/dev/null)
check "frontend liveness does NOT mention 'dependency'" "Move the dependency check out of livenessProbe" bash -c "! echo '$LIVE' | grep -q dependency"
check "frontend readiness DOES check 'dependency'" "Put the dependency check in readinessProbe" bash -c "echo '$READY' | grep -q dependency"
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
