
#!/usr/bin/env bash
# Deploy the fullstack application to the dedicated kind cluster.
set -euo pipefail

# Always execute from the project root.
cd "$(dirname "$0")/.."

# Configuration.
NS="fullstack"
CLUSTER="fullstack"
EXPECTED_CONTEXT="kind-fullstack"

BACKEND_IMAGE="fullstack-backend:0.1.0"
FRONTEND_IMAGE="fullstack-frontend:0.1.0"

# --------------------------------------------------
# 1. Check required tools
# --------------------------------------------------

for tool in kubectl kind docker; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Error: Required tool '$tool' is not installed or not in PATH." >&2
    exit 1
  fi
done

# Check Docker daemon availability.
if ! docker info >/dev/null 2>&1; then
  echo "Error: Docker daemon is not accessible." >&2
  exit 1
fi

# --------------------------------------------------
# 2. Protect the target Kubernetes cluster
# --------------------------------------------------

if ! kind get clusters | grep -Fxq "$CLUSTER"; then
  echo "Error: kind cluster '$CLUSTER' does not exist." >&2
  echo "Create it first using: kind create cluster --config kind/cluster.yaml" >&2
  exit 1
fi

CURRENT_CONTEXT="$(kubectl config current-context)"

if [[ "$CURRENT_CONTEXT" != "$EXPECTED_CONTEXT" ]]; then
  echo "Error: Wrong Kubernetes context." >&2
  echo "Expected: $EXPECTED_CONTEXT" >&2
  echo "Current:  $CURRENT_CONTEXT" >&2
  echo "Switch using: kubectl config use-context $EXPECTED_CONTEXT" >&2
  exit 1
fi

echo "Target cluster: $CLUSTER"
echo "Kubernetes context: $CURRENT_CONTEXT"

# --------------------------------------------------
# 3. Check environment configuration
# --------------------------------------------------

if [[ ! -f .env ]]; then
  echo "Error: Missing .env file." >&2
  echo "Create it using: cp .env.example .env" >&2
  exit 1
fi

# Validate required PostgreSQL credentials without sourcing .env.
for key in POSTGRES_USER POSTGRES_PASSWORD POSTGRES_DB; do
  if ! grep -Eq "^[[:space:]]*${key}[[:space:]]*=" .env; then
    echo "Error: Missing $key in .env." >&2
    exit 1
  fi
done

# Check that .env is ignored by Git when running inside a Git repository.
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if git ls-files --error-unmatch .env >/dev/null 2>&1; then
    echo "Error: .env is tracked by Git. Remove it from version control." >&2
    exit 1
  fi

  if ! git check-ignore -q .env; then
    echo "Error: .env is not ignored by Git." >&2
    echo "Add .env to .gitignore before continuing." >&2
    exit 1
  fi
fi

# --------------------------------------------------
# 4. Check application images
# --------------------------------------------------

for image in "$BACKEND_IMAGE" "$FRONTEND_IMAGE"; do
  if ! docker image inspect "$image" >/dev/null 2>&1; then
    echo "Error: Missing local image: $image" >&2
    echo "Run ./scripts/build-and-load.sh first." >&2
    exit 1
  fi
done

# --------------------------------------------------
# 5. Create namespace and application ConfigMap
# --------------------------------------------------

echo "Creating namespace and ConfigMap..."

kubectl apply -f k8s/base/namespace.yaml
kubectl apply -f k8s/base/configmap.yaml

# --------------------------------------------------
# 6. Create or update Kubernetes Secret
# --------------------------------------------------

echo "Creating or updating application Secret..."

kubectl -n "$NS" create secret generic app-secrets \
  --from-env-file=.env \
  --dry-run=client \
  -o yaml |
  kubectl apply --server-side --field-manager=deploy-script -f -

# --------------------------------------------------
# 7. Deploy PostgreSQL and Redis
# --------------------------------------------------

echo "Deploying PostgreSQL and Redis..."

kubectl apply -f k8s/base/postgres/ -f k8s/base/redis/

echo "Waiting for PostgreSQL..."

kubectl -n "$NS" rollout status \
  statefulset/postgres \
  --timeout=180s

echo "Waiting for Redis..."

kubectl -n "$NS" rollout status \
  deployment/redis \
  --timeout=120s

# --------------------------------------------------
# 8. Run database migrations
# --------------------------------------------------

echo "Recreating database migration Job..."

kubectl -n "$NS" delete job db-migrate --ignore-not-found

kubectl apply -f k8s/base/jobs/

echo "Waiting for database migration..."

if ! kubectl -n "$NS" wait \
  --for=condition=complete \
  job/db-migrate \
  --timeout=180s; then

  echo "Error: Database migration failed." >&2
  echo "Migration Job details:" >&2

  kubectl -n "$NS" describe job db-migrate >&2 || true

  echo "Migration logs:" >&2
  kubectl -n "$NS" logs job/db-migrate --all-containers=true >&2 || true

  exit 1
fi

echo "Database migration completed successfully."

# --------------------------------------------------
# 9. Deploy backend and frontend
# --------------------------------------------------

echo "Deploying backend and frontend..."

kubectl apply -f k8s/base/backend/ -f k8s/base/frontend/

echo "Waiting for backend..."

kubectl -n "$NS" rollout status \
  deployment/backend \
  --timeout=120s

echo "Waiting for frontend..."

kubectl -n "$NS" rollout status \
  deployment/frontend \
  --timeout=120s

# --------------------------------------------------
# 10. Verify Traefik before applying Ingress
# --------------------------------------------------

echo "Checking Traefik IngressClass..."

if ! kubectl get ingressclass traefik >/dev/null 2>&1; then
  echo "Error: Traefik IngressClass was not found." >&2
  echo "Install Traefik in the fullstack cluster first." >&2
  exit 1
fi

# --------------------------------------------------
# 11. Apply Ingress
# --------------------------------------------------

echo "Applying application Ingress..."

kubectl apply -f k8s/base/ingress.yaml

# --------------------------------------------------
# 12. Deployment summary
# --------------------------------------------------

echo
echo "Deployment completed successfully."
echo
echo "Namespace: $NS"
echo "Cluster:   $CLUSTER"
echo "Context:   $CURRENT_CONTEXT"
echo
echo "Application URL:"
echo "http://app.localtest.me"
echo
echo "Useful verification commands:"
echo "kubectl get pods -n $NS"
echo "kubectl get svc -n $NS"
echo "kubectl get ingress -n $NS"
