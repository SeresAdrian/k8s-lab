#!/usr/bin/env bash
# Deletes ONLY the lab cluster (default name: interview-labs). Other kind clusters are untouched.
set -euo pipefail
NAME="${CLUSTER_NAME:-interview-labs}"
kind delete cluster --name "$NAME"
