# Notes: Services

## Types
| Type | What you get |
|---|---|
| ClusterIP | virtual IP, in-cluster only |
| NodePort | ClusterIP + a port (30000-32767) opened on every node |
| LoadBalancer | NodePort + a cloud LB (Azure Load Balancer on AKS) |
| ExternalName | a DNS CNAME, no proxying |
| Headless (`clusterIP: None`) | no VIP; DNS returns the pod IPs |

## The mechanism
Service -> **selector** -> pods that are **Ready** -> listed in **EndpointSlices**. kube-proxy on every node watches those and writes iptables (or nftables/IPVS) rules: traffic to ClusterIP:port is DNAT'd to one pod IP:targetPort. The ClusterIP is not an interface, so it doesn't answer ping.

## "No endpoints" checklist
1. `kubectl get endpointslices -l kubernetes.io/service-name=<svc>` (or the older `kubectl get endpoints <svc>`): empty?
2. Selector vs pod labels: `kubectl get pods --show-labels`, `kubectl describe svc`
3. Are the pods Ready? (readiness probe failing -> removed from endpoints)
4. `targetPort` matches the container's real listening port? (named ports help)
5. Namespace right? DNS name right?
6. NetworkPolicy blocking? (lab 15)

## DNS
`<svc>.<ns>.svc.cluster.local`; pods get search domains `<ns>.svc.cluster.local svc.cluster.local cluster.local`, so within a namespace the short name works. CoreDNS (Deployment in kube-system) answers.

## Handy
```bash
kubectl get endpointslices -n lab05
kubectl run tmp --rm -it --image=busybox:1.36 --restart=Never -- sh
kubectl port-forward svc/web 8000:80
```
