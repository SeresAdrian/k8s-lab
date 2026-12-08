#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab01
echo "Lab 01 verification"
check "namespace lab01 exists" "kubectl create namespace lab01" kubectl get ns $NS
eq "pod web is Running" "kubectl apply -f starter/web-pod.yaml" Running "$(kubectl get pod web -n $NS -o jsonpath='{.status.phase}' 2>/dev/null)"
eq "pod web has label tier=frontend" "kubectl label pod web -n $NS tier=frontend" frontend "$(kubectl get pod web -n $NS -o jsonpath='{.metadata.labels.tier}' 2>/dev/null)"
eq "pod broken is Running (fixed)" "Read the Events in 'kubectl describe pod broken'" Running "$(kubectl get pod broken -n $NS -o jsonpath='{.status.phase}' 2>/dev/null)"
eq "pod hello is Running" "Task 5: kubectl run hello ..." Running "$(kubectl get pod hello -n $NS -o jsonpath='{.status.phase}' 2>/dev/null)"
eq "pod hello has label app=hello" "Use --labels=app=hello" hello "$(kubectl get pod hello -n $NS -o jsonpath='{.metadata.labels.app}' 2>/dev/null)"
eq "context lab01 defaults to namespace lab01" "Task 6: kubectl config set-context lab01 --namespace=lab01 ..." lab01 "$(kubectl config view -o jsonpath='{.contexts[?(@.name=="lab01")].context.namespace}' 2>/dev/null)"
check "my-notes.md: Task 4 root cause filled in" "Fill in the Root cause and Command lines in my-notes.md" bash -c "! grep -qE '^- (Root cause|Command that revealed it):[[:space:]]*\$' my-notes.md"
summary
