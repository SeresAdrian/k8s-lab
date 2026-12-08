# Solution

## Task 1
Everything works: frontend, backend, intruder and db are all reachable from each other (200). The database is open to any pod in the cluster, including `intruder`. Cluster networking is flat by default.

## Task 2
`solution/default-deny.yaml`. All requests now time out (`000`), including through Services: a Service just forwards to pod IPs, and the policy blocks those.

## Task 3
Typo: the policy selects `role: frontnd`, which matches no pod. Fixed in `solution/allow-frontend-fixed.yaml`. Now `frontend -> backend` returns 200, `intruder -> backend` still times out.

## Task 4
`solution/allow-backend-to-db.yaml`. Only `role=backend` pods reach `db`.

## Task 5
With all egress denied, `curl -sS -m 3 http://db` fails with `Resolving timed out` (the DNS query to kube-dns is dropped), while `curl http://<db pod IP>` fails with `Connection timed out` (the TCP connection itself is dropped). Both are blocked because *everything* is, but the name lookup fails first, which is why denying egress "breaks DNS".
`solution/egress-backend.yaml` allows kube-dns on 53 UDP+TCP and `db` on 80; everything else (for example frontend's pod IP) is blocked.
You must allow DNS explicitly because name resolution is itself an egress connection to the kube-dns pods.

## Task 6
`from: [{podSelector: A}, {namespaceSelector: B}]` (two items) = A **OR** B. One item containing both keys = A **AND** B (pods matching A in namespaces matching B). Mixing these up is the most common NetworkPolicy bug.

## Task 7
Violations typically listed: `allowPrivilegeEscalation != false`, `unrestricted capabilities (must drop ALL)`, `runAsNonRoot != true`, `seccompProfile`. Fixed pod: `solution/secure-pod.yaml`. Inside it `id` shows uid 10001; writing to `/` fails (read-only); writing to the emptyDir works.

## Task 8
With `warn` the pod is admitted and kubectl prints the same violations as warnings. Roll out gradually with `warn` + `audit` first, fix workloads, then `enforce`.

## Task 9 (model answer)
Per new team namespace: PSA labels (`enforce=baseline` or `restricted` plus `warn=restricted`), default-deny ingress and egress NetworkPolicies with an explicit DNS allow, namespace-scoped RBAC, ResourceQuota/LimitRange (lab 03), and Azure Policy for the rest. The network policy engine (Azure NPM, Calico or Cilium) is chosen when the cluster is created (and changing it later is restrictive), because it determines how the dataplane is wired; without one, NetworkPolicy objects are accepted but not enforced.
