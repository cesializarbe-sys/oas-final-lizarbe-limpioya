# Registro de créditos y costo estimado

## Sesiones en AWS

| Fecha | Horas encendido | Créditos al inicio | Créditos al final |
|---|---|---|---|
| Ninguna | 0 | — | — |

No se ejecutó nada en AWS: la estudiante ya había usado una cuenta gratuita y no podía acceder a un nuevo plan gratuito.

## Costo mensual estimado (24/7, 730 h, us-east-1)

Precios de referencia **sin verificar en AWS Pricing Calculator**.

| Recurso | Cálculo | USD/mes |
|---|---|---|
| Plano de control EKS | 0,10 × 730 | 73,00 |
| 2 nodos t3.small | 2 × 0,0208 × 730 | 30,37 |
| NAT Gateway (sin tráfico) | 0,045 × 730 | 32,85 |
| ALB (sin LCU) | 0,0225 × 730 | 16,43 |
| 3 IPv4 públicas | 3 × 0,005 × 730 | 10,95 |
| RDS db.t4g.micro | 0,016 × 730 | 11,68 |
| RDS 20 GB gp3 | 20 × 0,115 | 2,30 |
| Discos de nodos (40 GB) | 40 × 0,08 | 3,20 |
| 4 secretos | 4 × 0,40 | 1,60 |
| 2 alarmas | 2 × 0,10 | 0,20 |
| CloudFront, S3, ECR, SNS y tráfico | uso bajo | no incluido |
| **Total base** | | **182,58** |

Para reducirlo: apagar el ambiente fuera de las sesiones y usar endpoints de VPC o nodos Spot según el caso.
