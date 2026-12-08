# Notes: configuration

## Ways to consume
| Method | Updates live? | Notes |
|---|---|---|
| `env.valueFrom.configMapKeyRef` / `secretKeyRef` | **no** (fixed at start) | restart needed |
| `envFrom` | no | all keys become env vars |
| volume mount (`configMap`, `secret`) | **yes** (kubelet sync, up to ~1-2 min) | app must re-read the file |
| volume mount with `subPath` | **no** | common gotcha |
| command args via `$(VAR)` | no | |

## Secrets
- Stored base64 in etcd: **encoding, not encryption**. Protect with RBAC, encryption at rest (KMS), and by not committing them to git.
- Mounted as tmpfs (memory), env vars are easier to leak.
- `kubectl get secret x -o jsonpath='{.data.key}' | base64 -d`
- Types: `Opaque`, `kubernetes.io/dockerconfigjson` (image pull), `kubernetes.io/tls`.

## Failure modes
| Status | Cause |
|---|---|
| `CreateContainerConfigError` | referenced ConfigMap/Secret or **key** doesn't exist (not `optional`) |
| `ContainerCreating` (stuck) | a mounted ConfigMap/Secret *volume* source is missing |
| ImagePullBackOff | image/registry problem |

## Immutable
`immutable: true` on ConfigMap/Secret blocks edits (cheaper for the API server; protects from accidents). To change: create a new object with a new name and roll the workload.

## On AKS
- Workload Identity + Azure Key Vault + **Secrets Store CSI driver** (mount secrets as files, optionally sync to a K8s Secret), or External Secrets Operator.
- Roll config changes by changing a hash annotation (Helm `checksum/config`) so pods restart.
