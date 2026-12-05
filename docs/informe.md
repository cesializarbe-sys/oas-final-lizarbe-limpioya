# S13 · AP10: Despliegue de arquitectura cloud

## LimpioYa, lavandería a domicilio

**Estudiante:** Cesia Belén Lizarbe Mesajil
**Código:** [COMPLETAR]
**Curso:** OAS – Orquestadores y Automatización de Software
**Repositorio:** https://github.com/cesializarbe-sys/oas-final-lizarbe-limpioya · **Video:** [COMPLETAR]

> **Alcance real de esta entrega.** No dispongo de una cuenta AWS del plan gratuito, así que **nada se desplegó en AWS**. La solución se ejecutó en local con Docker Compose y Kubernetes (kind). El código de AWS está escrito; Terraform pasó `terraform validate`, sin `plan` ni `apply`.

<div class="salto"></div>

## 1. El caso

LimpioYa es una lavandería de barrio que recibe pedidos por teléfono y mensajes. Los clientes se anotan en un cuaderno, los precios cambian sin aviso y nadie sabe en qué etapa está cada prenda, por lo que algunos pedidos se pierden. La recepcionista necesita registrar clientes y pedidos; el operario, avanzar estados; el administrador, mantener precios; y el cliente, saber cómo va su pedido.

| ID | Caso de uso | Microservicios |
|---|---|---|
| CU1 | Registrar cliente | clientes |
| CU2 | Publicar y consultar servicios | catalogo |
| CU3 | Crear pedido de recojo | pedidos → clientes y catalogo |
| CU4 | Avanzar el estado del pedido | pedidos |
| CU5 | Consultar seguimiento | pedidos |

| Microservicio | Responsabilidad | Endpoints principales | Datos |
|---|---|---|---|
| catalogo | Servicios y precios | GET y POST /api/catalogo/servicios, GET /{id}, /health | catalogo.servicios |
| clientes | Datos de clientes | GET y POST /api/clientes, GET /{id}, /health | clientes.clientes |
| pedidos | Ciclo del pedido | GET y POST /api/pedidos, GET /{id}, PATCH /{id}/estado, /health | pedidos.pedidos |

<div class="salto"></div>

## 2. Arquitectura

### Diseño para AWS (no desplegado)
![](arquitectura.png)

### Lo desplegado en local
![](arquitectura-local.png)

**Diferencias:** Traefik reemplaza al ALB; Nginx, a S3 y CloudFront; PostgreSQL en contenedor, a RDS; Secrets creados por script, a Secrets Manager. No hay equivalente local de ECR, CloudWatch ni SNS.

| Componente | Servicio AWS | Por qué |
|---|---|---|
| Entrada y frontend | CloudFront + S3 | Un solo dominio, HTTPS y bucket privado |
| Enrutamiento de la API | ALB (Ingress) | Un balanceador para tres rutas |
| Microservicios | EKS, 2 nodos t3.small | Orquestación y autoescalado |
| Red | VPC en 2 zonas, 1 NAT | Nodos y datos privados con menor costo |
| Base de datos | RDS PostgreSQL | Gestionada y privada, un esquema por servicio |
| Imágenes | ECR | Registro privado con escaneo |
| Credenciales | Secrets Manager | Nada en Git |
| CI/CD | GitHub Actions con OIDC | Sin llaves de acceso |
| Monitoreo | CloudWatch + SNS | Alarmas por correo |

<div class="salto"></div>

## 3. Evidencias

### Fase 1 · Caso y diseño
`docs/caso.md` y los diagramas anteriores (editables en `.drawio`).

### Fase 2 · Microservicios y Docker (ejecutado)
Un Dockerfile multi-stage por microservicio. Salida de `docker compose ps`:

```
$ docker compose ps
SERVICE    STATUS                    PORTS
catalogo   Up 59 seconds (healthy)   3000/tcp
clientes   Up 59 seconds (healthy)   3000/tcp
db         Up 12 seconds (healthy)   5432/tcp
frontend   Up 4 seconds              127.0.0.1:8080->8080/tcp
pedidos    Up 59 seconds (healthy)   3000/tcp
```

Usuarios de los contenedores y aislamiento de datos (`pedidos_user` no accede al esquema de clientes):

```
catalogo uid=1000
clientes uid=1000
pedidos uid=1000
frontend uid=101
```

```
 pedidos_ve_clientes | pedidos_ve_pedidos 
---------------------+--------------------
 f                   | t
(1 row)
```

![](evidencias/fase2-web-compose.png)

### Fase 3 · Terraform (solo validado)
`infra/` define VPC, EKS, RDS privado con security group solo desde los nodos, ECR, S3 con CloudFront (OAC), Secrets Manager, SNS, alarmas y estado remoto en S3 con `use_lockfile`.

```
Success! The configuration is valid.
```

### Fase 4 · Despliegue en Kubernetes (kind, no EKS)

```
$ kubectl get nodes
NAME                     STATUS   ROLES           AGE     VERSION   INTERNAL-IP   EXTERNAL-IP   OS-IMAGE                       KERNEL-VERSION                             CONTAINER-RUNTIME
limpioya-control-plane   Ready    control-plane   3m52s   v1.37.0   172.21.0.2    <none>        Debian GNU/Linux 13 (trixie)   6.6.87.2-microsoft-standard-WSL2 (amd64)   containerd://2.3.4

$ kubectl get all -n limpioya
NAME                            READY   STATUS      RESTARTS   AGE
pod/catalogo-7c598cbd44-h6bnn   1/1     Running     0          42s
pod/catalogo-7c598cbd44-zfnhq   1/1     Running     0          42s
pod/clientes-5f8577f44c-j89hd   1/1     Running     0          42s
pod/clientes-5f8577f44c-vb8zf   1/1     Running     0          42s
pod/db-0                        1/1     Running     0          42s
pod/db-init-crnlt               0/1     Completed   0          42s
pod/frontend-69fbd67cfb-f6glr   1/1     Running     0          42s
pod/pedidos-75c6954577-bn8qx    1/1     Running     0          42s
pod/pedidos-75c6954577-pwh56    1/1     Running     0          42s

NAME               TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)    AGE
service/catalogo   ClusterIP   10.96.254.110   <none>        80/TCP     42s
service/clientes   ClusterIP   10.96.164.192   <none>        80/TCP     42s
service/db         ClusterIP   None            <none>        5432/TCP   42s
service/frontend   ClusterIP   10.96.160.32    <none>        80/TCP     42s
service/pedidos    ClusterIP   10.96.154.113   <none>        80/TCP     42s

NAME                       READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/catalogo   2/2     2            2           42s
deployment.apps/clientes   2/2     2            2           42s
deployment.apps/frontend   1/1     1            1           42s
deployment.apps/pedidos    2/2     2            2           42s

NAME                                  DESIRED   CURRENT   READY   AGE
replicaset.apps/catalogo-7c598cbd44   2         2         2       42s
replicaset.apps/clientes-5f8577f44c   2         2         2       42s
replicaset.apps/frontend-69fbd67cfb   1         1         1       42s
replicaset.apps/pedidos-75c6954577    2         2         2       42s

NAME                  READY   AGE
statefulset.apps/db   1/1     42s

NAME                                          REFERENCE            TARGETS              MINPODS   MAXPODS   REPLICAS   AGE
horizontalpodautoscaler.autoscaling/pedidos   Deployment/pedidos   cpu: <unknown>/60%   2         6         2          42s

NAME                STATUS     COMPLETIONS   DURATION   AGE
job.batch/db-init   Complete   1/1           32s        42s

$ kubectl get configmap,secret,pvc -n limpioya
NAME                             DATA   AGE
configmap/db-config-b2kb4hcgh9   4      42s
configmap/db-sql-5b665kd7fh      2      42s
configmap/kube-root-ca.crt       1      45s

NAME                 TYPE     DATA   AGE
secret/catalogo-db   Opaque   2      44s
secret/clientes-db   Opaque   2      43s
secret/db-master     Opaque   2      44s
secret/pedidos-db    Opaque   2      43s
```

```
$ kubectl describe ingress -n limpioya
Name:             limpioya
Labels:           <none>
Namespace:        limpioya
Address:          
Ingress Class:    traefik
Default backend:  <default>
Rules:
  Host        Path  Backends
  ----        ----  --------
  *           
              /api/catalogo   catalogo:http (10.244.0.7:3000,10.244.0.8:3000)
              /api/clientes   clientes:http (10.244.0.9:3000,10.244.0.10:3000)
              /api/pedidos    pedidos:http (10.244.0.13:3000,10.244.0.12:3000)
              /               frontend:http (10.244.0.11:8080)
Annotations:  <none>
Events:       <none>
```

Casos de uso a través del Ingress:

```
CU1 Registrar cliente (clientes)
  OK    POST /api/clientes -> 201
        {"id":1,"nombre":"Rosa Quispe","telefono":"987654321","direccion":"Jr. Union 245, Canete"}
CU2 Publicar y consultar servicios (catalogo)
  OK    POST /api/catalogo/servicios -> 201
        {"id":5,"nombre":"Zapatillas 9612867","unidad":"prenda","precio":15}
  OK    GET /api/catalogo/servicios -> 200
        {"servicios":[{"id":1,"nombre":"Lavado y secado","unidad":"kg","precio":6.5},{"id":2,"nombre":"Lavado y planchado","unidad":"kg","precio":9},{"id":3,"nombre":"Edredon","unidad":"prenda","precio":22},{"id":4,"nombre":"Terno al seco
CU3 Pedir recojo (pedidos llama a clientes y catalogo)
  OK    POST /api/pedidos -> 201
        {"id":1,"cliente_id":1,"cliente_nombre":"Rosa Quispe","direccion":"Jr. Union 245, Canete","servicio_id":1,"servicio_nombre":"Lavado y secado","cantidad":4,"total":26,"estado":"recibido","creado_en":"2026-12-05T01:47:39.455Z"}
CU4 Avanzar el estado del pedido (pedidos)
  OK    PATCH /api/pedidos/1/estado -> 200
        {"id":1,"cliente_id":1,"cliente_nombre":"Rosa Quispe","direccion":"Jr. Union 245, Canete","servicio_id":1,"servicio_nombre":"Lavado y secado","cantidad":4,"total":26,"estado":"recogido","creado_en":"2026-12-05T01:47:39.455Z"}
  OK    PATCH /api/pedidos/1/estado -> 409
        {"error":"No se puede pasar de recogido a entregado"}
CU5 Consultar seguimiento (pedidos)
  OK    GET /api/pedidos/1 -> 200
        {"id":1,"cliente_id":1,"cliente_nombre":"Rosa Quispe","direccion":"Jr. Union 245, Canete","servicio_id":1,"servicio_nombre":"Lavado y secado","cantidad":4,"total":26,"estado":"recogido","creado_en":"2026-12-05T01:47:39.455Z"}
Validaciones
  OK    POST /api/pedidos -> 422
        {"error":"El cliente no existe"}
  OK    POST /api/clientes -> 400
        {"error":"nombre es obligatorio (maximo 120 caracteres)"}
RESULTADO: todos los casos de uso correctos
```

![](evidencias/fase4-web-kind.png)

### Fase 5 · CI/CD
`.github/workflows/ci-cd.yml` construye las imágenes, las despliega en un clúster kind temporal de GitHub y prueba los casos de uso. El trabajo que publica en ECR y despliega en EKS está escrito, pero no se ejecuta sin AWS.

Ejecución exitosa (https://github.com/cesializarbe-sys/oas-final-lizarbe-limpioya/actions/runs/47466271888): `desplegar-en-kind` correcto y `desplegar-en-aws` omitido.

![](evidencias/fase5-actions.png)

Actualización manual sin cortes en el clúster local:

```
$ kubectl set image deployment/pedidos pedidos=limpioya/pedidos:v1.1.0
deployment.apps/pedidos image updated
Waiting for deployment "pedidos" rollout to finish: 1 out of 2 new replicas have been updated...
Waiting for deployment "pedidos" rollout to finish: 1 out of 2 new replicas have been updated...
Waiting for deployment "pedidos" rollout to finish: 1 out of 2 new replicas have been updated...
Waiting for deployment "pedidos" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "pedidos" rollout to finish: 1 old replicas are pending termination...
deployment "pedidos" successfully rolled out

RESUMEN del bucle: 90 peticiones, 0 con error

Primeras:
20:55:25 HTTP 200 "version":"v1.0.0"
20:55:26 HTTP 200 "version":"v1.0.0"
20:55:27 HTTP 200 "version":"v1.0.0"
20:55:28 HTTP 200 "version":"v1.0.0"
Ultimas:
20:56:50 HTTP 200 "version":"v1.1.0"
20:56:51 HTTP 200 "version":"v1.1.0"
20:56:52 HTTP 200 "version":"v1.1.0"
20:56:53 HTTP 200 "version":"v1.1.0"
```

### Fase 6 · Carga, monitoreo, costo y limpieza
Prueba con k6 (hasta 30 usuarios virtuales, 4 minutos): 386 484 peticiones, 0 % de error, p95 de 40,98 ms. El HPA pasó de 2 a 6 réplicas y volvió a 2.

```
$ kubectl get hpa pedidos -n limpioya  (cada 15 s durante la prueba)
20:47:49 [carga] pedidos   Deployment/pedidos   cpu: <unknown>/60%   2     6     2     50s
20:48:20 [carga] pedidos   Deployment/pedidos   cpu: 311%/60%   2     6     2     80s
20:48:35 [carga] pedidos   Deployment/pedidos   cpu: 429%/60%   2     6     6     96s
20:51:58 [sin-carga] pedidos   Deployment/pedidos   cpu: 548%/60%   2     6     6     4m59s
20:53:45 [sin-carga] pedidos   Deployment/pedidos   cpu: 2%/60%   2     6     4     6m46s
20:54:47 [sin-carga] pedidos   Deployment/pedidos   cpu: 3%/60%   2     6     2     7m48s
```

**Alarmas:** definidas en `infra/monitoring.tf` (CPU de RDS y errores 5XX del ALB, con SNS). **No se provocaron** porque requieren AWS.

<div class="salto"></div>

## 4. Decisiones de arquitectura (resumen)

1. **Tres microservicios** por capacidad de negocio; `pedidos` consulta a los otros por HTTP y escala por separado (`adr/001`).
2. **Una instancia PostgreSQL** con un esquema y un usuario por servicio: aislamiento real con menor costo (`adr/002`).
3. **CloudFront + un ALB** con rutas por servicio: un dominio, sin CORS (`adr/003`).

## 5. Costos y registro de créditos

Sesiones en AWS: ninguna (0 horas, sin créditos consumidos).

Costo mensual estimado 24/7: **182,58 USD** (EKS 73,00; nodos 30,37; NAT 32,85; ALB 16,43; IPv4 10,95; RDS 13,98; discos 3,20; secretos y alarmas 1,80). Son precios de referencia **sin verificar en AWS Pricing Calculator**; no incluyen CloudFront, S3, ECR ni tráfico. Detalle en `costos.md`.

## 6. Problemas encontrados y soluciones

| Problema | Causa | Solución |
|---|---|---|
| Sin cuenta AWS disponible | Plan gratuito ya usado | Ejecución local y AWS solo como código |
| Falló la instalación de Traefik | El chart cambió `service.type` por `service.spec.type` | Se revisó `helm show values` y se corrigió |
| La base y el frontend quedaban detenidos al reiniciar Docker | Sin política de reinicio | `restart: unless-stopped` |
| HPA mostraba `<unknown>` el primer minuto | metrics-server aún sin datos | Esperar las primeras métricas |

## Fuentes
Módulos `terraform-aws-modules/vpc` y `eks`; política IAM oficial del AWS Load Balancer Controller.
