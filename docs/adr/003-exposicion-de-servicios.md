# ADR 3: Un solo dominio con CloudFront, ALB e Ingress por ruta

**Contexto.** El frontend estático y tres APIs deben ser accesibles sin problemas de CORS.

**Opciones evaluadas.**
1. Un balanceador por servicio: tres veces el costo.
2. Un Ingress (un ALB) con rutas, y CloudFront delante para el frontend y `/api/*`.
3. API Gateway delante del clúster: más funciones, más piezas y costo.

**Decisión.** Opción 2. CloudFront sirve el frontend desde un S3 privado (OAC) y reenvía `/api/*` al ALB sin caché. El ALB enruta `/api/catalogo`, `/api/clientes` y `/api/pedidos`, y solo admite tráfico desde CloudFront (lista de prefijos).

**Consecuencias.** Un único dominio y HTTPS hacia el usuario sin comprar dominio. El tramo CloudFront-ALB va en HTTP. Como el Ingress crea el ALB, Terraform se aplica en dos pasos, automatizados en `scripts/aws-up.sh`. En local, Traefik cumple el papel del ALB con las mismas rutas.

**Costo.** Un ALB, unos 16 USD al mes más uso (estimación sin verificar).
