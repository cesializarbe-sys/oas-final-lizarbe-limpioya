'use strict';
// pedidos: unica responsabilidad, el ciclo de vida de un pedido de lavado.
// Los datos de clientes y precios se piden por HTTP a sus duenos; nunca se leen sus tablas.
const { createService, httpError, positiveId } = require('./lib');

const CLIENTES_URL = process.env.CLIENTES_URL;
const CATALOGO_URL = process.env.CATALOGO_URL;
const ESTADOS = ['recibido', 'recogido', 'lavando', 'listo', 'entregado'];
const COLUMNS = `id, cliente_id, cliente_nombre, direccion, servicio_id, servicio_nombre,
  cantidad::float AS cantidad, total::float AS total, estado, creado_en`;

async function fetchFrom(url, notFound) {
  let res;
  try {
    res = await fetch(url, { signal: AbortSignal.timeout(3000) });
  } catch {
    throw httpError(503, 'Un servicio necesario no responde, intenta de nuevo');
  }
  if (res.status === 404) throw httpError(422, notFound);
  if (!res.ok) throw httpError(503, 'Un servicio necesario no responde, intenta de nuevo');
  return res.json();
}

createService('pedidos', (app, { pool, version }) => {
  app.get('/api/pedidos', async (req, res) => {
    const { rows } = await pool.query(`SELECT ${COLUMNS} FROM pedidos ORDER BY id DESC LIMIT 50`);
    res.json({ version, pod: process.env.HOSTNAME, pedidos: rows });
  });

  app.get('/api/pedidos/:id', async (req, res) => {
    const { rows } = await pool.query(`SELECT ${COLUMNS} FROM pedidos WHERE id = $1`, [positiveId(req.params.id)]);
    if (!rows.length) throw httpError(404, 'Pedido no encontrado');
    res.json(rows[0]);
  });

  app.post('/api/pedidos', async (req, res) => {
    const clienteId = positiveId(req.body?.cliente_id, 'cliente_id');
    const servicioId = positiveId(req.body?.servicio_id, 'servicio_id');
    const cantidad = Number(req.body?.cantidad);
    if (!Number.isFinite(cantidad) || cantidad <= 0 || cantidad > 200) throw httpError(400, 'cantidad no es valida');

    const [cliente, servicio] = await Promise.all([
      fetchFrom(`${CLIENTES_URL}/api/clientes/${clienteId}`, 'El cliente no existe'),
      fetchFrom(`${CATALOGO_URL}/api/catalogo/servicios/${servicioId}`, 'El servicio no existe'),
    ]);
    const total = Math.round(cantidad * servicio.precio * 100) / 100;

    const { rows } = await pool.query(
      `INSERT INTO pedidos (cliente_id, cliente_nombre, direccion, servicio_id, servicio_nombre, cantidad, total)
       VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING ${COLUMNS}`,
      [cliente.id, cliente.nombre, cliente.direccion, servicio.id, servicio.nombre, cantidad, total],
    );
    res.status(201).json(rows[0]);
  });

  // El estado solo puede avanzar un paso a la vez
  app.patch('/api/pedidos/:id/estado', async (req, res) => {
    const id = positiveId(req.params.id);
    const destino = ESTADOS.indexOf(req.body?.estado);
    if (destino < 1) throw httpError(400, `estado debe ser uno de: ${ESTADOS.slice(1).join(', ')}`);
    const { rows } = await pool.query(
      `UPDATE pedidos SET estado = $1 WHERE id = $2 AND estado = $3 RETURNING ${COLUMNS}`,
      [ESTADOS[destino], id, ESTADOS[destino - 1]],
    );
    if (!rows.length) {
      const found = await pool.query('SELECT estado FROM pedidos WHERE id = $1', [id]);
      if (!found.rows.length) throw httpError(404, 'Pedido no encontrado');
      throw httpError(409, `No se puede pasar de ${found.rows[0].estado} a ${ESTADOS[destino]}`);
    }
    res.json(rows[0]);
  });
});
