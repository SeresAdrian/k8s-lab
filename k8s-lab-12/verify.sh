#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab12
echo "Lab 12 verification"
eq "ConfigMap LOG_LEVEL is debug" "Task 2: set LOG_LEVEL: debug in app-config" debug "$(kubectl get cm app-config -n $NS -o jsonpath='{.data.LOG_LEVEL}' 2>/dev/null)"
check "pod cfg sees the updated file (mounted ConfigMap refreshed)" "Edit the file content too (app.properties) and wait ~1-2 minutes" bash -c "kubectl exec -n $NS cfg -- cat /etc/app/app.properties | diff -q - <(kubectl get cm app-config -n $NS -o jsonpath='{.data.app\.properties}') >/dev/null"
eq "pod cfg env var is still the OLD value (info)" "Env vars don't update without a restart. (If you restarted the pod this check will say 'debug': that is also fine, you proved the point.)" info "$(kubectl exec -n $NS cfg -- sh -c 'echo $LOG_LEVEL' 2>/dev/null | sed 's/debug/info/')"
eq "Secret db-creds has a username key" "Task 3: kubectl create secret generic db-creds ..." app "$(kubectl get secret db-creds -n $NS -o jsonpath='{.data.username}' 2>/dev/null | base64 -d 2>/dev/null)"
eq "pod broken-cfg is Running (fixed)" "Fix the key name and create the Secret; delete & re-apply the pod" Running "$(kubectl get pod broken-cfg -n $NS -o jsonpath='{.status.phase}' 2>/dev/null)"
eq "ConfigMap frozen is immutable" "immutable: true" true "$(kubectl get cm frozen -n $NS -o jsonpath='{.immutable}' 2>/dev/null)"
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
