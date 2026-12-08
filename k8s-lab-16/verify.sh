#!/usr/bin/env bash
# UNVERIFIED. Checks the Azure lab through kubectl. Run it BEFORE cleanup. Needs ./.kubeconfig from scripts/01.
cd "$(dirname "$0")"; source ../_shared/lib.sh
export KUBECONFIG="$PWD/.kubeconfig"
NS=lab16
echo "Lab 16 verification (unverified script)"
[ -f "$KUBECONFIG" ] || { echo "No .kubeconfig: run scripts/01-create-cluster.sh first"; exit 1; }
eq "gpupool nodes carry the sku=gpu taint" "scripts/02-gpu-style-pool.sh (--node-taints sku=gpu:NoSchedule)" gpu "$(kubectl get nodes -l pool=gpu -o jsonpath='{.items[0].spec.taints[?(@.key=="sku")].value}' 2>/dev/null)"
GPUNODE="$(kubectl get nodes -l pool=gpu -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)"
eq "inference pod runs on the gpupool node" "Add toleration + nodeSelector pool: gpu to inference" "$GPUNODE" "$(kubectl get pod -n $NS -l app=inference -o jsonpath='{.items[0].spec.nodeName}' 2>/dev/null)"
eq "no web pod runs on the gpupool node" "web must not tolerate the taint" 0 "$(kubectl get pod -n $NS -l app=web -o jsonpath='{range .items[*]}{.spec.nodeName}{"\n"}{end}' 2>/dev/null | grep -c "^${GPUNODE}$")"
check "wi-test pod logs show the Key Vault secret value" "Fix the pod label and the ServiceAccount annotation; wait for RBAC propagation" bash -c "kubectl logs -n $NS wi-test 2>/dev/null | grep -q 'secret value: hello-from-keyvault'"
check "a KEDA ScaledObject exists for web" "scripts/04-keda.sh" kubectl get scaledobject web-cron -n $NS
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
