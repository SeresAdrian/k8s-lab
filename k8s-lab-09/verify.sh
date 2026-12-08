#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab09
echo "Lab 09 verification"
check "metrics API works (kubectl top nodes)" "Run ./install-metrics-server.sh and wait ~1 minute" kubectl top nodes
check "burner has a CPU request" "Add resources.requests.cpu to the burner container" test -n "$(kubectl get deploy burner -n $NS -o jsonpath='{.spec.template.spec.containers[0].resources.requests.cpu}' 2>/dev/null)"
eq "HPA CPU target is 50" "averageUtilization: 50" 50 "$(kubectl get hpa burner -n $NS -o jsonpath='{.spec.metrics[0].resource.target.averageUtilization}' 2>/dev/null)"
MAX=$(kubectl get hpa burner -n $NS -o jsonpath='{.spec.maxReplicas}' 2>/dev/null); check "HPA maxReplicas >= 3 (is ${MAX:-unset})" "spec.maxReplicas: 5" test "${MAX:-0}" -ge 3
CUR=$(kubectl get hpa burner -n $NS -o jsonpath='{.status.currentMetrics[0].resource.current.averageUtilization}' 2>/dev/null); check "HPA reports numeric utilisation (is '${CUR:-unknown}')" "Fix requests, then wait 1-2 minutes for metrics" test -n "$CUR"
W=$(kubectl get hpa burner -n $NS -o jsonpath='{.spec.behavior.scaleDown.stabilizationWindowSeconds}' 2>/dev/null); check "scaleDown stabilization <= 120s (is ${W:-default 300})" "Task 3 step 2: add behavior.scaleDown" test "${W:-300}" -le 120
check "PDB burner-pdb exists" "Task 4" kubectl get pdb burner-pdb -n $NS
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
