#!/usr/bin/env bash
# Destruye el ambiente de AWS. NO EJECUTADO en esta entrega.
set -euo pipefail
cd "$(dirname "$0")/.."
# El ALB lo creo el cluster: se borra antes para no dejarlo huerfano
terraform -chdir=infra apply -var alb_ready=false
kubectl delete ingress --all -n limpioya --ignore-not-found --timeout=5m
terraform -chdir=infra destroy
