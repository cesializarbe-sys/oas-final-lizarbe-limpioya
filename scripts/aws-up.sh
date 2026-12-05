#!/usr/bin/env bash
# Despliegue completo en AWS. NO EJECUTADO en esta entrega (sin cuenta AWS disponible).
set -euo pipefail
cd "$(dirname "$0")/.."
: "${TF_STATE_BUCKET:?define TF_STATE_BUCKET (salida de infra/bootstrap)}"
REGION=us-east-1
tf() { terraform -chdir=infra "$@"; }
out() { tf output -raw "$1"; }

tf init -backend-config="bucket=$TF_STATE_BUCKET"
tf apply
aws eks update-kubeconfig --region $REGION --name "$(out cluster_name)"

helm repo add eks https://aws.github.io/eks-charts --force-update
helm repo add external-secrets https://charts.external-secrets.io --force-update
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/ --force-update
helm upgrade --install metrics-server metrics-server/metrics-server -n kube-system --wait
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller -n kube-system --wait \
  --set clusterName="$(out cluster_name)" --set region=$REGION --set vpcId="$(out vpc_id)" \
  --set replicaCount=1 --set serviceAccount.name=aws-load-balancer-controller
helm upgrade --install external-secrets external-secrets/external-secrets -n external-secrets --create-namespace --wait \n  --set webhook.create=false --set certController.create=false

REGISTRY=$(out ecr_registry)
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin "$REGISTRY"
for s in catalogo clientes pedidos; do
  docker build --platform linux/amd64 --provenance=false -t "$REGISTRY/limpioya/$s:v1.0.0" "services/$s"
  docker push "$REGISTRY/limpioya/$s:v1.0.0"
done

SECRET_NAME=$(aws secretsmanager describe-secret --secret-id "$(out rds_secret_arn)" --query Name --output text)
PREFIX_LIST=$(aws ec2 describe-managed-prefix-lists --filters Name=prefix-list-name,Values=com.amazonaws.global.cloudfront.origin-facing --query 'PrefixLists[0].PrefixListId' --output text)
kubectl apply -f k8s/base/namespace.yaml
kubectl delete job db-init -n limpioya --ignore-not-found
kubectl kustomize k8s/overlays/eks \
  | sed -e "s|ECR_REGISTRY|$REGISTRY|g" -e "s|RDS_HOST|$(out rds_host)|g" \
        -e "s|RDS_SECRET_NAME|$SECRET_NAME|g" -e "s|CLOUDFRONT_PREFIX_LIST|$PREFIX_LIST|g" \
  | kubectl apply -f -
kubectl wait --for=condition=complete job/db-init -n limpioya --timeout=5m
for s in catalogo clientes pedidos; do kubectl rollout status deployment/$s -n limpioya --timeout=5m; done

aws elbv2 wait load-balancer-available --region $REGION --names limpioya-alb
tf apply -var alb_ready=true

aws s3 sync frontend/src "s3://$(out frontend_bucket)" --delete
aws cloudfront create-invalidation --distribution-id "$(out cloudfront_distribution_id)" --paths '/*' >/dev/null
echo "https://$(out cloudfront_domain)"
