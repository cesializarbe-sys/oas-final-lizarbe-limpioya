# ADR 2: Una instancia PostgreSQL con un esquema por servicio

**Contexto.** La consigna exige RDS privado y que ningún servicio lea datos de otro, con presupuesto limitado.

**Opciones evaluadas.**
1. Una instancia RDS por servicio: máximo aislamiento, triple costo.
2. Una instancia con un esquema y un usuario por servicio.
3. Un esquema compartido: barato, pero rompe la propiedad de los datos.
4. DynamoDB: sin administración de instancia, pero no cumple el mínimo de RDS.

**Decisión.** Opción 2, PostgreSQL en `db.t4g.micro`, 20 GB gp3, Single-AZ. El aislamiento lo impone la base: `pedidos_user` no tiene permiso `USAGE` sobre los esquemas de otros (comprobado en local). Un Job idempotente crea esquemas, usuarios y tablas.

**Consecuencias.** La instancia es un punto único de falla y la carga de un servicio puede afectar a los demás. Separar una base más adelante es posible porque no hay consultas cruzadas. En local, PostgreSQL en contenedor reemplaza a RDS.

**Costo.** Alrededor de 14 USD al mes encendida 24/7 (estimación sin verificar), frente a unos 42 USD con tres instancias.
