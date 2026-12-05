# Guion del video (6 a 8 minutos, con tu voz) · ejecución local

## Antes de grabar (Git Bash, en la carpeta del proyecto)

```bash
bash scripts/kind-up.sh      # deja pedidos en v1.0.0
```
Abre: http://localhost:8088, `docs/arquitectura.png`, `docs/arquitectura-local.png`, GitHub Actions y dos terminales (A y B).

## 0:00 Presentación
"Soy Cesia Belén Lizarbe Mesajil, código [código]. Mi negocio es LimpioYa, una lavandería a domicilio. No tengo cuenta AWS disponible, así que demuestro todo en local; el código de AWS está en el repositorio pero no lo ejecuté."

## 0:30 Diagramas
Explica el diseño en AWS (CloudFront, S3, ALB, EKS, RDS, Secrets Manager, GitHub Actions, CloudWatch, SNS) y qué reemplaza cada pieza en local.

## 1:45 Clúster
```bash
kubectl get all -n limpioya
kubectl describe ingress -n limpioya
```
"Hay tres microservicios con dos réplicas, cada uno con su Service. El Ingress enruta por ruta."

## 2:30 Casos de uso en el navegador
Registra un cliente, agrega un servicio, crea un pedido, avanza su estado. En CU3 di: "pedidos consulta a clientes y catalogo por sus Services y calcula el total; nunca lee sus tablas".

## 4:00 HPA
```bash
# A
kubectl get hpa pedidos -n limpioya -w
# B
k6 run -e BASE_URL=http://localhost:8088 load-test/k6.js
```
"El objetivo es 60 % de CPU sobre el request de 50 milicores; entre 2 y 6 réplicas." Pausa la grabación mientras sube y baja (unos 8 minutos en total).

## 5:15 Actualización sin cortes
```bash
docker build --provenance=false --build-arg APP_VERSION=v1.1.0 -t limpioya/pedidos:v1.1.0 services/pedidos
kind load docker-image limpioya/pedidos:v1.1.0 --name limpioya
kubectl set image deployment/pedidos pedidos=limpioya/pedidos:v1.1.0 -n limpioya
kubectl rollout status deployment/pedidos -n limpioya
```
Recarga la web: el encabezado muestra v1.1.0.

## 6:00 Pipeline
Cambia `services/pedidos/VERSION`, haz commit y push, y muestra la ejecución en Actions (puedes cortar la espera). "El pipeline construye, despliega en un clúster kind temporal y prueba los casos de uso. La parte de ECR y EKS está escrita, pero no se ejecuta."

## 6:45 Terraform, alarmas y cierre
Muestra `infra/` y `infra/monitoring.tf`. "Las alarmas están definidas; no pude provocarlas sin AWS."
```bash
terraform -chdir=infra validate
kind delete cluster --name limpioya
kind get clusters
```
"Destruí el clúster local. Gracias."
