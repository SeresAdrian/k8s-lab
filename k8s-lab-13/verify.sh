#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab13
echo "Lab 13 verification"
G=$(kubectl get pod bad-grace -n $NS -o jsonpath='{.spec.terminationGracePeriodSeconds}' 2>/dev/null)
check "bad-grace: grace period (${G:-unset}s) covers its 15s preStop + 5s cleanup" "Raise terminationGracePeriodSeconds above preStop + cleanup time (>= 20)" test "${G:-0}" -ge 20
PS=$(kubectl get deploy graceful -n $NS -o jsonpath='{.spec.template.spec.containers[0].lifecycle.preStop}' 2>/dev/null)
check "graceful: has a preStop hook" "Add lifecycle.preStop (sleep 3)" test -n "$PS"
GG=$(kubectl get deploy graceful -n $NS -o jsonpath='{.spec.template.spec.terminationGracePeriodSeconds}' 2>/dev/null)
check "graceful: terminationGracePeriodSeconds >= 15 (is ${GG:-default 30})" "Set it under the pod spec" test "${GG:-30}" -ge 15
eq "graceful: 2 ready replicas" "kubectl rollout status deploy/graceful -n lab13" 2 "$(kubectl get deploy graceful -n $NS -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
POD=$(kubectl get pod -n $NS -l app=graceful -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -n "$POD" ]; then
  START=$(date +%s); kubectl delete pod "$POD" -n $NS --wait=true >/dev/null 2>&1; T=$(( $(date +%s)-START ))
  check "graceful: pod deletion took ${T}s (< 10s)" "Add a SIGTERM trap and make sure PID 1 handles it" test "$T" -lt 10
else bad "graceful: no pod to time" "Apply starter/graceful.yaml"; fi
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
