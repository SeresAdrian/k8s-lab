#!/usr/bin/env bash
# UNVERIFIED. Enables the AKS KEDA add-on and renders a cron ScaledObject whose window covers "now" (UTC).
set -euo pipefail
source "$(dirname "$0")/00-env.sh"
az aks update --resource-group "$RG" --name "$AKS" --enable-keda
kubectl -n kube-system get pods | grep -i keda || true
# Window: from 1 minute ago to 9 minutes from now, in UTC (cron "minute hour * * *").
read -r START_MIN START_HOUR END_MIN END_HOUR < <(python3 - <<'PY'
from datetime import datetime, timedelta, timezone
n=datetime.now(timezone.utc); s=n-timedelta(minutes=1); e=n+timedelta(minutes=9)
print(s.minute, s.hour, e.minute, e.hour)
PY
)
export START_MIN START_HOUR END_MIN END_HOUR
envsubst '${START_MIN} ${START_HOUR} ${END_MIN} ${END_HOUR}' < "$LAB_DIR/starter/keda-scaledobject.yaml.tpl" > "$LAB_DIR/.rendered/keda-scaledobject.yaml"
kubectl apply -f "$LAB_DIR/.rendered/keda-scaledobject.yaml"
echo "Watch:  kubectl get scaledobject,hpa,deploy -n $K8S_NS -w"
