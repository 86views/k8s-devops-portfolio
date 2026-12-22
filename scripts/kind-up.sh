
#!/usr/bin/env bash
# Create the local fullstack kind cluster and install Traefik.
set -euo pipefail

# Always execute from the project root.
cd "$(dirname "$0")/.."

# --------------------------------------------------
# 1. Configuration
# --------------------------------------------------

CLUSTER="fullstack"
EXPECTED_CONTEXT="kind-fullstack"

KIND_CONFIG="k8s/kind/kind-config.yaml"
TRAEFIK_VALUES="k8s/kind/traefik-values.yaml"

TRAEFIK_NAMESPACE="traefik"
TRAEFIK_RELEASE="traefik"
TRAEFIK_CHART="traefik/traefik"

# Set this to a specific chart version for reproducible installations.
# Example: TRAEFIK_CHART_VERSION=YOUR_VERIFIED_VERSION ./scripts/kind-up.sh
TRAEFIK_CHART_VERSION="${TRAEFIK_CHART_VERSION:-}"

# --------------------------------------------------
# 2. Check required tools
# --------------------------------------------------

for cmd in docker kind kubectl helm; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: Required tool '$cmd' is not installed or not in PATH." >&2
    exit 1
  fi
done

# Check Docker daemon availability.
if ! docker info >/dev/null 2>&1; then
  echo "Error: Docker daemon is not accessible." >&2
  echo "Check Docker Desktop and its WSL integration." >&2
  exit 1
fi

# --------------------------------------------------
# 3. Validate configuration files
# --------------------------------------------------

for file in "$KIND_CONFIG" "$TRAEFIK_VALUES"; do
  if [[ ! -f "$file" ]]; then
    echo "Error: Required configuration file not found: $file" >&2
    exit 1
  fi
done

# --------------------------------------------------
# 4. Create or reuse the kind cluster
# --------------------------------------------------

if kind get clusters | grep -Fxq "$CLUSTER"; then
  echo "kind cluster '$CLUSTER' already exists."
  echo "Reusing existing cluster."
else
  echo "Creating kind cluster '$CLUSTER'..."

  kind create cluster \
    --name "$CLUSTER" \
    --config "$KIND_CONFIG" \
    --wait 180s
fi

# --------------------------------------------------
# 5. Select and verify Kubernetes context
# --------------------------------------------------

kubectl config use-context "$EXPECTED_CONTEXT"

CURRENT_CONTEXT="$(kubectl config current-context)"

if [[ "$CURRENT_CONTEXT" != "$EXPECTED_CONTEXT" ]]; then
  echo "Error: Wrong Kubernetes context." >&2
  echo "Expected: $EXPECTED_CONTEXT" >&2
  echo "Current:  $CURRENT_CONTEXT" >&2
  exit 1
fi

echo "Waiting for Kubernetes nodes..."

kubectl wait \
  --for=condition=Ready \
  nodes \
  --all \
  --timeout=180s

kubectl cluster-info

# --------------------------------------------------
# 6. Add and update Traefik Helm repository
# --------------------------------------------------

echo "Configuring Traefik Helm repository..."

helm repo add traefik https://traefik.github.io/charts --force-update
helm repo update traefik

# --------------------------------------------------
# 7. Install or upgrade Traefik
# --------------------------------------------------

echo "Installing Traefik Ingress Controller..."

HELM_ARGS=(
  upgrade --install "$TRAEFIK_RELEASE" "$TRAEFIK_CHART"
  --namespace "$TRAEFIK_NAMESPACE"
  --create-namespace
  --values "$TRAEFIK_VALUES"
  --wait
  --timeout 5m
)

if [[ -n "$TRAEFIK_CHART_VERSION" ]]; then
  HELM_ARGS+=(--version "$TRAEFIK_CHART_VERSION")
else
  echo "Warning: No Traefik chart version specified; Helm will use the latest available chart." >&2
fi

helm "${HELM_ARGS[@]}"

# --------------------------------------------------
# 8. Verify Traefik installation
# --------------------------------------------------

echo "Waiting for Traefik Deployment..."

kubectl -n "$TRAEFIK_NAMESPACE" rollout status \
  deployment/"$TRAEFIK_RELEASE" \
  --timeout=180s

echo "Checking Traefik IngressClass..."

if ! kubectl get ingressclass traefik >/dev/null 2>&1; then
  echo "Error: Traefik IngressClass was not created." >&2
  echo "Check the Traefik Helm installation and logs." >&2
  exit 1
fi

# --------------------------------------------------
# 9. Display cluster information
# --------------------------------------------------

echo
echo "=========================================="
echo "Fullstack Kubernetes cluster is ready."
echo "=========================================="
echo
echo "Cluster:   $CLUSTER"
echo "Context:   $CURRENT_CONTEXT"
echo "Namespace: $TRAEFIK_NAMESPACE"
echo
echo "Traefik resources:"
kubectl get pods,svc -n "$TRAEFIK_NAMESPACE"
echo
echo "IngressClass:"
kubectl get ingressclass traefik
echo
echo "Next steps:"
echo "1. ./scripts/build-and-load.sh"
echo "2. ./scripts/deploy.sh"
