#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab11
echo "Lab 11 verification"
eq "StatefulSet db has 3 ready replicas" "kubectl apply -f solution/db-fixed.yaml after fixing serviceName" 3 "$(kubectl get sts db -n $NS -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
eq "serviceName is db" "Fix spec.serviceName and re-create the StatefulSet" db "$(kubectl get sts db -n $NS -o jsonpath='{.spec.serviceName}' 2>/dev/null)"
eq "headless service db exists" "clusterIP: None" None "$(kubectl get svc db -n $NS -o jsonpath='{.spec.clusterIP}' 2>/dev/null)"
eq "3 PVCs exist (data-db-0..2)" "Created by volumeClaimTemplates" 3 "$(kubectl get pvc -n $NS --no-headers 2>/dev/null | grep -c '^data-db-')"
eq "per-pod DNS db-0.db resolves" "serviceName must equal the headless Service name" ok "$(kubectl run vt-$RANDOM -n $NS --rm -i --restart=Never --image=busybox:1.28 --command -- sh -c 'nslookup db-0.db.lab11.svc.cluster.local >/dev/null 2>&1 && echo ok || echo fail' 2>/dev/null | grep -m1 -E '^(ok|fail)$')"
eq "db-1 still has its own identity file" "Each pod writes /data/id on first start" "I am db-1" "$(kubectl exec -n $NS db-1 -- cat /data/id 2>/dev/null)"
eq "retention policy whenScaled: Delete" "Task 4 step 3" Delete "$(kubectl get sts db -n $NS -o jsonpath='{.spec.persistentVolumeClaimRetentionPolicy.whenScaled}' 2>/dev/null)"
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
