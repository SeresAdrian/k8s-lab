apiVersion: keda.sh/v1alpha1
kind: ScaledObject
metadata:
  name: web-cron
  namespace: lab16
spec:
  scaleTargetRef:
    name: web
  minReplicaCount: 1
  maxReplicaCount: 5
  triggers:
    - type: cron
      metadata:
        timezone: UTC
        start: "${START_MIN} ${START_HOUR} * * *"
        end: "${END_MIN} ${END_HOUR} * * *"
        desiredReplicas: "3"
