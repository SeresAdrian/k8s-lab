#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab02
echo "Lab 02 verification"
eq "deployment web has 3 ready replicas" "kubectl apply -f starter/web-deploy.yaml" 3 "$(kubectl get deploy web -n $NS -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
eq "pod 'pinned' runs on worker2 via spec.nodeName" "Task 6: create a pod with spec.nodeName: interview-labs-worker2" interview-labs-worker2 "$(kubectl get pod pinned -n $NS -o jsonpath='{.spec.nodeName}' 2>/dev/null)"
SCHED=$(kubectl get events -n $NS --field-selector involvedObject.name=pinned,reason=Scheduled -o name 2>/dev/null | wc -l | tr -d ' ')
eq "pod 'pinned' has no Scheduled event (scheduler bypassed)" "Set spec.nodeName instead of using nodeSelector" 0 "$SCHED"
eq "worker nodes are schedulable again (no cordon left behind)" "kubectl uncordon interview-labs-worker interview-labs-worker2 interview-labs-worker3" 0 "$(kubectl get nodes -o jsonpath='{range .items[*]}{.spec.unschedulable}{"\n"}{end}' | grep -c true)"
check "my-answers.md has no TODO left" "Replace every TODO in my-answers.md with your own words" bash -c '! grep -q TODO my-answers.md'
summary
