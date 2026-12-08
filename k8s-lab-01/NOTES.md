# Notes: cluster anatomy and pods

## Control plane (on AKS you do not manage these)
| Component | Job |
|---|---|
| kube-apiserver | The only front door. Auth, admission, validation, writes to etcd |
| etcd | The only source of truth (key-value store) |
| kube-scheduler | Picks a node for each unscheduled pod |
| kube-controller-manager | Runs the reconcile loops (Deployment, ReplicaSet, Node, ...) |

## On every node
| Component | Job |
|---|---|
| kubelet | Makes the node match the pods assigned to it, via the container runtime (CRI) |
| container runtime | containerd (not Docker) |
| kube-proxy | Programs Service routing rules |
| CNI plugin | Pod networking (kindnet here, Azure CNI / Cilium on AKS) |

## Useful commands
```bash
kubectl get pods -A -o wide
kubectl describe pod <name>        # Events at the bottom are the first place to look
kubectl get events --sort-by=.lastTimestamp
kubectl logs <pod> [-c container] [--previous]
kubectl label pod web tier=frontend
kubectl get pods -l tier=frontend -L tier
kubectl config get-contexts
kubectl config set-context lab01 --cluster=kind-interview-labs --user=kind-interview-labs --namespace=lab01
```

## Pod status cheat sheet
| Status | Usual cause |
|---|---|
| Pending | Not scheduled (resources, taints, selectors) or volume not bound |
| ContainerCreating | Pulling image, mounting volume, CNI problem |
| ErrImagePull / ImagePullBackOff | Wrong image/tag, private registry without credentials, no network |
| CrashLoopBackOff | Process exits; read `logs --previous` |
| CreateContainerConfigError | Missing ConfigMap/Secret key |
