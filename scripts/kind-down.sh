
#!/usr/bin/env bash
# Delete the fullstack kind cluster.
# WARNING: This deletes Kubernetes resources and cluster-local data.

set -euo pipefail

CLUSTER="fullstack"

echo "WARNING: You are about to delete kind cluster: $CLUSTER"
echo "This will remove its Kubernetes resources and cluster-local storage."
echo "Your separate k8s-learning cluster will not be targeted."
echo

if ! command -v kind >/dev/null 2>&1; then
  echo "Error: kind is not installed or not in PATH." >&2
  exit 1
fi

if ! kind get clusters | grep -Fxq "$CLUSTER"; then
  echo "Cluster '$CLUSTER' does not exist. Nothing to delete."
  exit 0
fi

read -r -p "Are you sure you want to delete '$CLUSTER'? Type DELETE to confirm: " CONFIRM

if [[ "$CONFIRM" != "DELETE" ]]; then
  echo "Deletion cancelled."
  exit 0
fi

echo "Deleting kind cluster '$CLUSTER'..."

kind delete cluster --name "$CLUSTER"

echo "Cluster '$CLUSTER' has been deleted."
echo "Your other kind clusters have not been targeted."
