#!/usr/bin/env bash
# Crea el cluster kind y despliega todo. Se usa igual en local y en GitHub Actions.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PATH:/c/Program Files/Docker/Docker/resources/bin"
CTX=kind-limpioya
k() { kubectl --context "$CTX" "$@"; }

kind get clusters 2>/dev/null | grep -qx limpioya || kind create cluster --config k8s/kind-cluster.yaml --wait 3m

helm repo add traefik https://traefik.github.io/charts --force-update >/dev/null
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/ --force-update >/dev/null
helm --kube-context "$CTX" upgrade --install traefik traefik/traefik -n traefik --create-namespace \
  --set service.spec.type=NodePort --set ports.web.nodePort=30080 --wait >/dev/null
helm --kube-context "$CTX" upgrade --install metrics-server metrics-server/metrics-server -n kube-system \
  --set 'args={--kubelet-insecure-tls}' --wait >/dev/null

version() { tr -d '[:space:]' < "services/$1/VERSION"; }
for s in catalogo clientes pedidos; do
  v=$(version $s)
  docker build -q --provenance=false --build-arg APP_VERSION="$v" -t "limpioya/$s:$v" -t "limpioya/$s:v1.0.0" "services/$s" >/dev/null
  kind load docker-image "limpioya/$s:$v" "limpioya/$s:v1.0.0" --name limpioya
done
docker build -q --provenance=false -t limpioya/frontend:v1.0.0 frontend >/dev/null
kind load docker-image limpioya/frontend:v1.0.0 --name limpioya

k apply -f k8s/base/namespace.yaml
# Claves aleatorias: se crean en el cluster y nunca se guardan en el repositorio
clave() { head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
existe() { [ -n "$(k get secret "$1" -n limpioya --ignore-not-found -o name)" ]; }
existe db-master || k create secret generic db-master -n limpioya \
  --from-literal=PGUSER=admin_limpioya --from-literal=PGPASSWORD="$(clave)"
for s in catalogo clientes pedidos; do
  existe "$s-db" || k create secret generic "$s-db" -n limpioya \
    --from-literal=DB_USER="${s}_user" --from-literal=DB_PASSWORD="$(clave)"
done

k delete job db-init -n limpioya --ignore-not-found >/dev/null
k apply -k k8s/overlays/local
for s in catalogo clientes pedidos; do k set image deployment/$s "$s=limpioya/$s:$(version $s)" -n limpioya; done
k rollout status statefulset/db -n limpioya --timeout=5m
k wait --for=condition=complete job/db-init -n limpioya --timeout=5m
for s in catalogo clientes pedidos frontend; do k rollout status deployment/$s -n limpioya --timeout=5m; done
echo "LimpioYa disponible en http://localhost:8088"
