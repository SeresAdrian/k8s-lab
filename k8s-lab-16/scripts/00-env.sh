# Source this file: `source scripts/00-env.sh`. UNVERIFIED: check every value for your subscription.
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# A short random suffix keeps Key Vault / resource names unique. Stored so reruns reuse it.
SUFFIX_FILE="$LAB_DIR/.suffix"
[ -f "$SUFFIX_FILE" ] || python3 -c 'import random,string;print("".join(random.choices(string.ascii_lowercase+string.digits,k=5)))' > "$SUFFIX_FILE"
SUFFIX="$(cat "$SUFFIX_FILE")"

export LOCATION="${LOCATION:-westeurope}"          # pick a region close to you with quota
export RG="rg-k8s-lab16-$SUFFIX"
export AKS="aks-lab16-$SUFFIX"
export VM_SIZE="${VM_SIZE:-Standard_D2s_v5}"       # ordinary VM used as a stand-in for GPU nodes; check availability/quota
export IDENTITY="id-lab16-$SUFFIX"
export KV="kvlab16$SUFFIX"                         # 3-24 chars, globally unique, alphanumeric
export SECRET_NAME="lab-secret"
export SECRET_VALUE="hello-from-keyvault"          # a harmless test value, never a real secret
export K8S_NS="lab16"
export SA_NAME="wi-sa"
export KUBECONFIG="$LAB_DIR/.kubeconfig"           # keeps your normal kubectl context untouched
mkdir -p "$LAB_DIR/.rendered"
echo "Lab 16 env: RG=$RG AKS=$AKS LOCATION=$LOCATION VM_SIZE=$VM_SIZE (kubeconfig: $KUBECONFIG)"
