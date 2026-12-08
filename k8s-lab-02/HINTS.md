# Hints

## Task 1
Events come from several components. In the `From` column you should see `deployment-controller`, `replicaset-controller`, `default-scheduler` and `kubelet`. Sort them in the order they appear.

## Task 3
After the delete, the ReplicaSet controller notices `actual (2) != desired (3)` through its watch. Nobody "told" it about the delete specifically.

## Task 5
If you get "no such file" for certificates, you are not on the control-plane's etcd pod. List etcd pods with `kubectl get pods -n kube-system | grep etcd` and use that exact name.

## Task 6
Look at the first lines of the Events: a normal pod has `Scheduled ... default-scheduler`. A pinned pod skips the scheduler completely.

## Task 7
`Pending` pods with the event `FailedScheduling` come from the **scheduler**. The Deployment and ReplicaSet controllers did their job as soon as the Pod objects *existed*.
Don't forget the control-plane node: it has a `NoSchedule` taint, so with all three workers cordoned there is nowhere to go.
