# Caso: LimpioYa, lavandería a domicilio

## Problema y usuarios

LimpioYa es una lavandería de barrio que recibe pedidos por teléfono y mensajes. Los datos de los clientes se anotan en un cuaderno, los precios cambian sin que el cliente se entere y nadie sabe en qué etapa está cada prenda. En días de lluvia y fines de semana los pedidos se acumulan y algunos se pierden.

**Usuarios:**
- **Recepcionista:** registra clientes y crea pedidos de recojo.
- **Operario de lavado:** avanza el estado de cada pedido.
- **Administrador:** mantiene el catálogo de servicios y precios.
- **Cliente:** consulta en qué estado está su pedido.

**Necesitan:** un registro único de clientes, precios actualizados, pedidos con total calculado automáticamente y seguimiento del estado.

## Casos de uso

| ID | Caso de uso | Actor | Microservicios |
|---|---|---|---|
| CU1 | Registrar un cliente con su dirección de recojo | Recepcionista | clientes |
| CU2 | Publicar y consultar servicios y precios | Administrador | catalogo |
| CU3 | Crear un pedido de recojo con total calculado | Recepcionista | pedidos → clientes y catalogo |
| CU4 | Avanzar el estado: recibido, recogido, lavando, listo, entregado | Operario | pedidos |
| CU5 | Consultar el seguimiento de un pedido | Cliente | pedidos |

## Microservicios

| Nombre | Responsabilidad | Endpoints | Datos (esquema propio) |
|---|---|---|---|
| catalogo | Servicios y precios | `GET /api/catalogo/servicios`, `GET /api/catalogo/servicios/{id}`, `POST /api/catalogo/servicios`, `GET /health` | `catalogo.servicios` |
| clientes | Datos de clientes | `GET /api/clientes`, `GET /api/clientes/{id}`, `POST /api/clientes`, `GET /health` | `clientes.clientes` |
| pedidos | Ciclo de vida del pedido | `GET /api/pedidos`, `GET /api/pedidos/{id}`, `POST /api/pedidos`, `PATCH /api/pedidos/{id}/estado`, `GET /health` | `pedidos.pedidos` |

Además, cada servicio expone `GET /health/ready` (incluye la base de datos).
