# LimpioYa · Lavandería a domicilio (S13 · AP10)

Tres microservicios (`catalogo`, `clientes`, `pedidos`) con PostgreSQL y un frontend web.

> **Alcance:** la solución se ejecutó **en local** (Docker Compose y Kubernetes en kind). No se desplegó en AWS por no contar con una cuenta del plan gratuito. El Terraform y los manifiestos de EKS están escritos; Terraform solo se **validó** (`terraform validate`), nunca se aplicó.

**Informe:** [docs/informe.pdf](docs/informe.pdf)
**Video:** https://youtu.be/CoG455wN1LU

![Arquitectura propuesta](docs/arquitectura.png)

![Ejecución local](docs/arquitectura-local.png)

## Estructura

| Carpeta | Contenido |
|---|---|
| `services/` | Un microservicio por carpeta, con su Dockerfile |
| `frontend/` | Web estática |
| `docker-compose.yml` | Entorno local completo |
| `k8s/` | Kustomize: `base`, `overlays/local` y `overlays/eks` |
| `infra/` | Terraform para AWS (`bootstrap/` crea el bucket del estado) |
| `.github/workflows/` | Pipeline de CI/CD |
| `tests/`, `load-test/` | Casos de uso y prueba de carga |
| `docs/` | Caso, diagramas, ADR, costos, evidencias e informe |

## Requisitos

Docker Desktop, kind, kubectl, Helm, Git Bash, PowerShell 7 y k6.

## Ejecutar con Docker Compose

```powershell
./scripts/compose-up.ps1                 # http://localhost:8080
bash tests/casos-de-uso.sh http://localhost:8080
docker compose down        # agrega -v para borrar los datos
```

## Ejecutar en Kubernetes (kind)

En Git Bash:

```bash
bash scripts/kind-up.sh                  # http://localhost:8088
bash tests/casos-de-uso.sh http://localhost:8088
bash load-test/registrar-hpa.sh          # carga de 4 min y registro del HPA
kind delete cluster --name limpioya      # destruir
```

## AWS (preparado, no ejecutado)

```bash
terraform -chdir=infra/bootstrap init && terraform -chdir=infra/bootstrap apply
cp infra/terraform.tfvars.example infra/terraform.tfvars   # completar
export TF_STATE_BUCKET=<salida state_bucket>
bash scripts/aws-up.sh
bash scripts/aws-down.sh
```

## Seguridad

Las claves se generan al azar en cada entorno y no se guardan en Git. Contenedores sin root. Cada microservicio usa su propio usuario de base de datos.

## Fuentes

Módulos `terraform-aws-modules/vpc` y `eks`; política IAM oficial del AWS Load Balancer Controller.
