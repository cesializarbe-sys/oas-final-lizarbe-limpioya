# ADR 1: División en tres microservicios

**Contexto.** LimpioYa maneja clientes, precios y pedidos. Cambian por motivos distintos y los pedidos concentran la carga.

**Opciones evaluadas.**
1. Un monolito: simple de operar, pero escala todo junto.
2. Tres servicios por capacidad de negocio: catalogo, clientes y pedidos.
3. Cinco o más (pagos, notificaciones, reparto): más realista, pero sin casos de uso que lo justifiquen hoy.

**Decisión.** Opción 2. Cada servicio es dueño de sus datos. `pedidos` consulta a `clientes` y `catalogo` por HTTP mediante sus Services y guarda una copia del nombre, dirección y precio calculado, para que un cambio posterior no altere pedidos antiguos.

**Consecuencias.** `pedidos` puede escalar solo. Crear un pedido depende de los otros dos: si no responden, devuelve 503 tras 3 segundos. No hay claves foráneas entre servicios.

**Costo.** Tres imágenes, tres Deployments y tres repositorios ECR. En capacidad, 6 pods como mínimo, que caben en 2 nodos t3.small.
