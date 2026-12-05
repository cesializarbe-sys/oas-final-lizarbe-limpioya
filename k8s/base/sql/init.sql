-- Idempotente. Cada microservicio es dueno de su esquema y no puede leer los de otros.
\set ON_ERROR_STOP on

SELECT format('CREATE ROLE %I LOGIN', r) FROM unnest(ARRAY['catalogo_user','clientes_user','pedidos_user']) r
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) \gexec

ALTER ROLE catalogo_user PASSWORD :'catalogo_pw';
ALTER ROLE clientes_user PASSWORD :'clientes_pw';
ALTER ROLE pedidos_user  PASSWORD :'pedidos_pw';

-- En RDS el usuario maestro no es superusuario: necesita pertenecer al rol para crear en su nombre
GRANT catalogo_user, clientes_user, pedidos_user TO CURRENT_USER;

CREATE SCHEMA IF NOT EXISTS catalogo AUTHORIZATION catalogo_user;
CREATE SCHEMA IF NOT EXISTS clientes AUTHORIZATION clientes_user;
CREATE SCHEMA IF NOT EXISTS pedidos  AUTHORIZATION pedidos_user;

ALTER ROLE catalogo_user SET search_path = catalogo;
ALTER ROLE clientes_user SET search_path = clientes;
ALTER ROLE pedidos_user  SET search_path = pedidos;

SET ROLE catalogo_user;
CREATE TABLE IF NOT EXISTS catalogo.servicios (
  id     SERIAL PRIMARY KEY,
  nombre VARCHAR(120) NOT NULL UNIQUE,
  unidad VARCHAR(20)  NOT NULL,
  precio NUMERIC(10,2) NOT NULL CHECK (precio > 0)
);
INSERT INTO catalogo.servicios (nombre, unidad, precio) VALUES
  ('Lavado y secado', 'kg', 6.50),
  ('Lavado y planchado', 'kg', 9.00),
  ('Edredon', 'prenda', 22.00),
  ('Terno al seco', 'prenda', 18.00)
ON CONFLICT (nombre) DO NOTHING;
RESET ROLE;

SET ROLE clientes_user;
CREATE TABLE IF NOT EXISTS clientes.clientes (
  id        SERIAL PRIMARY KEY,
  nombre    VARCHAR(120) NOT NULL,
  telefono  VARCHAR(15)  NOT NULL,
  direccion VARCHAR(200) NOT NULL
);
RESET ROLE;

SET ROLE pedidos_user;
CREATE TABLE IF NOT EXISTS pedidos.pedidos (
  id              SERIAL PRIMARY KEY,
  cliente_id      INTEGER NOT NULL,      -- referencia logica, sin clave foranea entre servicios
  cliente_nombre  VARCHAR(120) NOT NULL,
  direccion       VARCHAR(200) NOT NULL,
  servicio_id     INTEGER NOT NULL,
  servicio_nombre VARCHAR(120) NOT NULL,
  cantidad        NUMERIC(8,2)  NOT NULL,
  total           NUMERIC(10,2) NOT NULL,
  estado          VARCHAR(20) NOT NULL DEFAULT 'recibido',
  creado_en       TIMESTAMPTZ NOT NULL DEFAULT now()
);
RESET ROLE;
