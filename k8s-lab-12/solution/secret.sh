#!/usr/bin/env bash
# Fake lab credentials only.
kubectl create secret generic db-creds -n lab12 --from-literal=username=app --from-literal=password=s3cr3t-lab --dry-run=client -o yaml | kubectl apply -f -
