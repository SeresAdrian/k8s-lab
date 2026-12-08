# Lab 14: Custom resources and a tiny controller (the operator pattern)

**Interview topic:** CRDs, validation, controllers/reconcile loops, ownerReferences and garbage collection, why ML platforms are operators
**Book:** ch. 18.1 "Defining custom API objects" (printed pp. 508-519), plus ch. 11 (controllers)
**Time:** 75 minutes
**Namespace:** `lab14`

## Why this matters
KubeRay, Kubeflow, Volcano, Kueue and the GPU Operator are all "a CRD + a controller". You will build
a toy version: a `ModelServer` resource that a shell-script controller turns into a Deployment.
(Real controllers use Go/Python with watches. The reconcile *idea* is identical.)

## Setup
```bash
kubectl create namespace lab14
```

## Homework

### Task 1: A CRD teaches the API server a new noun
```bash
kubectl apply -f starter/crd.yaml
kubectl api-resources | grep -i modelserver
kubectl explain modelserver.spec
```
1. What is the full resource name, the short name and the API group/version?
2. Which parts of `starter/crd.yaml` are the *schema*, and which is the *status subresource*? Why a separate status?

### Task 2: A CRD alone does nothing
```bash
kubectl apply -f starter/modelserver-demo.yaml
kubectl get modelservers -n lab14
kubectl get deploy -n lab14
```
The object is stored in etcd and nothing else happens. Explain in one sentence why. (No controller is watching it.)

### Task 3: Validation (troubleshooting)
1. Try to create a ModelServer with `replicas: 50` (copy the demo and change it). It is **accepted**. 
2. Edit `starter/crd.yaml` so that `replicas` must be between 1 and 10 and defaults to 1. Re-apply the CRD.
3. Delete the over-sized object you created in step 1 (`kubectl delete ms toobig -n lab14`; objects created before the schema change stay in etcd). Then confirm `replicas: 50` is now rejected with a clear error, and that a ModelServer with no `replicas` gets the default.
Why is validation in the CRD schema better than validating inside your controller?

### Task 4: Write the controller
`starter/controller.sh` is a reconcile loop with three `TODO`s:
1. read `spec.replicas`,
2. make the Deployment **owned** by the ModelServer (`ownerReferences`),
3. write the observed ready count back into `status.readyReplicas`.
Complete it, then run it in a second terminal: `./starter/controller.sh`
Expected: a Deployment `ms-demo` appears with the right replicas, labelled with the model name, and
`kubectl get modelservers -n lab14` shows READY and MODEL columns.
Then change `spec.replicas` on the ModelServer to 3 and watch the Deployment follow.

### Task 5: Drift correction (level-triggered)
While the controller runs: `kubectl scale deploy ms-demo -n lab14 --replicas=1`. What happens within a few seconds and why? Relate this to "level-triggered vs edge-triggered" from lab 02.

### Task 6: Garbage collection
Stop the controller (Ctrl-C), then delete the ModelServer. What happens to the Deployment `ms-demo` and **which mechanism** did that (the controller isn't running)? What would have happened without the `ownerReferences`?

### Task 7: Design questions (my-answers.md)
1. What does a production controller do that this loop doesn't? (Watch/informers instead of polling, work queues with retries and backoff, finalizers for external cleanup, leader election, status conditions, events.)
2. When would you write an operator, and when is a Helm chart enough?
3. Name two ML-platform operators and the CRDs they introduce.

## Target state (checked by `verify.sh`)
Run the controller once with ModelServer `demo` (replicas 2) present, then run the verifier while it is still running or right after.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
# stop the controller (Ctrl-C), then:
kubectl delete namespace lab14
kubectl delete crd modelservers.ai.example.com
```

## Interview questions to rehearse aloud
- What is a CRD and what is a controller? Which one gives the object behaviour?
- Describe the reconcile loop. Why must it be idempotent?
- What are ownerReferences and finalizers for?
- How would you design a CRD for "an LLM deployment on GPU nodes"? Which fields are spec, which are status?
