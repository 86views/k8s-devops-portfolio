
#!/usr/bin/env bash
# Build both images and load them into the fullstack kind cluster.
set -euo pipefail

cd "$(dirname "$0")/.."

TAG="${1:-0.1.0}"
CLUSTER="fullstack"

# Check required tools.
for tool in docker kind; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Error: $tool is not installed or not in PATH." >&2
    exit 1
  fi
done

# Check Docker availability.
if ! docker info >/dev/null 2>&1; then
  echo "Error: Docker daemon is not accessible." >&2
  exit 1
fi

# Check target kind cluster.
if ! kind get clusters | grep -qx "$CLUSTER"; then
  echo "Error: kind cluster '$CLUSTER' does not exist." >&2
  echo "Create it first using: kind create cluster --config kind/cluster.yaml" >&2
  exit 1
fi

echo "Building backend image..."
docker build -t "fullstack-backend:${TAG}" app/backend

echo "Building frontend image..."
docker build -t "fullstack-frontend:${TAG}" app/frontend

echo "Loading images into kind cluster: ${CLUSTER}..."
kind load docker-image \
  "fullstack-backend:${TAG}" \
  "fullstack-frontend:${TAG}" \
  --name "$CLUSTER"

echo "Successfully built and loaded both images."
