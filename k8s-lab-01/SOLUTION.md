# Solution

## Task 1
apiserver, etcd, scheduler and controller-manager are static pods in `/etc/kubernetes/manifests` on the control-plane node. kube-proxy and kindnet are DaemonSets. CoreDNS is a Deployment.

## Task 3
```bash
kubectl label pod web -n lab01 tier=frontend
kubectl get pods -n lab01 -l tier=frontend
kubectl get pods -n lab01 -L tier
kubectl label pod web -n lab01 tier-          # remove
```

## Task 4
Root cause: the image is `ngnix:1.27` (typo for `nginx`). Revealed by `kubectl describe pod broken` Events: `Failed to pull image "ngnix:1.27" ... not found`.
```bash
kubectl delete pod broken -n lab01
kubectl apply -f solution/broken-pod-fixed.yaml
```
Other real-world causes of ImagePullBackOff: wrong tag, private registry without `imagePullSecrets` (on AKS: ACR not attached to the cluster), no outbound network, rate limiting.

## Task 5
```bash
kubectl run hello -n lab01 --image=busybox:1.36 --labels=app=hello \
  --command -- sh -c 'while true; do hostname; sleep 10; done'
```

## Task 6
```bash
kubectl config set-context lab01 --cluster=kind-interview-labs --user=kind-interview-labs --namespace=lab01
kubectl config use-context lab01
kubectl config use-context kind-interview-labs   # switch back
```

## Task 7
A bare pod is not recreated: nothing watches it. A ReplicaSet (usually via a Deployment) does. Lab 02 shows who does what.
