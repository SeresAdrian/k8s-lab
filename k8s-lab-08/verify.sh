#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab08
echo "Lab 08 verification"
eq "PVC data is Bound" "Apply starter/pvc.yaml and a pod that mounts it" Bound "$(kubectl get pvc data -n $NS -o jsonpath='{.status.phase}' 2>/dev/null)"
eq "pod reader is Running" "kubectl apply -f starter/reader-pod.yaml (uncordon nodes first)" Running "$(kubectl get pod reader -n $NS -o jsonpath='{.status.phase}' 2>/dev/null)"
eq "data survived: /data/hello.txt says hello" "Task 1 step 3 wrote it from pod 'writer'" hello "$(kubectl exec -n $NS reader -- cat /data/hello.txt 2>/dev/null)"
eq "StorageClass keep has reclaimPolicy Retain" "Task 4 step 2" Retain "$(kubectl get sc keep -o jsonpath='{.reclaimPolicy}' 2>/dev/null)"
eq "StorageClass keep uses WaitForFirstConsumer" "volumeBindingMode: WaitForFirstConsumer" WaitForFirstConsumer "$(kubectl get sc keep -o jsonpath='{.volumeBindingMode}' 2>/dev/null)"
eq "no node left cordoned" "kubectl uncordon <node>" 0 "$(kubectl get nodes -o jsonpath='{range .items[*]}{.spec.unschedulable}{"\n"}{end}' | grep -c true)"
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
