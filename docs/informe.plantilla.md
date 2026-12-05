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

{{fase2-compose-ps.txt}}

Usuarios de los contenedores y aislamiento de datos (`pedidos_user` no accede al esquema de clientes):

{{fase2-sin-root.txt}}

{{fase2-aislamiento.txt}}

![](evidencias/fase2-web-compose.png)

### Fase 3 · Terraform (solo validado)
`infra/` define VPC, EKS, RDS privado con security group solo desde los nodos, ECR, S3 con CloudFront (OAC), Secrets Manager, SNS, alarmas y estado remoto en S3 con `use_lockfile`.

{{fase3-terraform-validate.txt}}

### Fase 4 · Despliegue en Kubernetes (kind, no EKS)

{{fase4-kubectl-get-all.txt}}

{{fase4-ingress.txt}}

Casos de uso a través del Ingress:

{{fase4-casos-kind.txt}}

![](evidencias/fase4-web-kind.png)

### Fase 5 · CI/CD
`.github/workflows/ci-cd.yml` construye las imágenes, las despliega en un clúster kind temporal de GitHub y prueba los casos de uso. El trabajo que publica en ECR y despliega en EKS está escrito, pero no se ejecuta sin AWS.

Ejecución exitosa (https://github.com/cesializarbe-sys/oas-final-lizarbe-limpioya/actions/runs/47466271888): `desplegar-en-kind` correcto y `desplegar-en-aws` omitido.

![](evidencias/fase5-actions.png)

Actualización manual sin cortes en el clúster local:

{{fase5-actualizacion.txt}}

### Fase 6 · Carga, monitoreo, costo y limpieza
Prueba con k6 (hasta 30 usuarios virtuales, 4 minutos): 386 484 peticiones, 0 % de error, p95 de 40,98 ms. El HPA pasó de 2 a 6 réplicas y volvió a 2.

{{fase6-hpa.txt}}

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
