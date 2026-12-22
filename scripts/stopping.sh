
#!/usr/bin/env bash
# Stop the fullstack kind cluster at the end of the workday.
# This preserves the cluster, Kubernetes resources and PostgreSQL data.
set -euo pipefail

CLUSTER="fullstack"

echo "Preparing to stop kind cluster: $CLUSTER"

# Check required tools.
for cmd in kind docker; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: Required tool '$cmd' is not installed." >&2
    exit 1
  fi
done

# Check Docker is accessible.
if ! docker info >/dev/null 2>&1; then
  echo "Error: Docker daemon is not accessible." >&2
  exit 1
fi

# Confirm that the cluster exists.
if ! kind get clusters | grep -Fxq "$CLUSTER"; then
  echo "Cluster '$CLUSTER' does not exist. Nothing to stop."
  exit 0
fi

# Get only the Docker containers belonging to this kind cluster.
mapfile -t NODES < <(kind get nodes --name "$CLUSTER")

if [[ ${#NODES[@]} -eq 0 ]]; then
  echo "Error: No nodes found for cluster '$CLUSTER'." >&2
  exit 1
fi

echo "Stopping the following cluster nodes:"
printf ' - %s\n' "${NODES[@]}"

# Stop the containers gracefully, allowing up to 30 seconds.
docker stop --time 30 "${NODES[@]}"

echo
echo "Cluster '$CLUSTER' has been stopped."
echo "Your Kubernetes resources and PostgreSQL data are preserved."
echo "Your separate k8s-learning cluster has not been targeted."
