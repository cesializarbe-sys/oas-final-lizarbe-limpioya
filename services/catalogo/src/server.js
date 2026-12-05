'use strict';
// catalogo: unica responsabilidad, los servicios de lavanderia y sus precios
const { createService, httpError, text, positiveId } = require('./lib');

const COLUMNS = 'id, nombre, unidad, precio::float AS precio';

createService('catalogo', (app, { pool }) => {
  app.get('/api/catalogo/servicios', async (req, res) => {
    const { rows } = await pool.query(`SELECT ${COLUMNS} FROM servicios ORDER BY id LIMIT 100`);
    res.json({ servicios: rows });
  });

  app.get('/api/catalogo/servicios/:id', async (req, res) => {
    const { rows } = await pool.query(`SELECT ${COLUMNS} FROM servicios WHERE id = $1`, [positiveId(req.params.id)]);
    if (!rows.length) throw httpError(404, 'Servicio no encontrado');
    res.json(rows[0]);
  });

  app.post('/api/catalogo/servicios', async (req, res) => {
    const nombre = text(req.body?.nombre, 'nombre');
    const unidad = text(req.body?.unidad, 'unidad', 20);
    const precio = Number(req.body?.precio);
    if (!['kg', 'prenda'].includes(unidad)) throw httpError(400, 'unidad debe ser kg o prenda');
    if (!Number.isFinite(precio) || precio <= 0 || precio > 10000) throw httpError(400, 'precio no es valido');
    const { rows } = await pool.query(
      `INSERT INTO servicios (nombre, unidad, precio) VALUES ($1, $2, $3) RETURNING ${COLUMNS}`,
      [nombre, unidad, precio],
    );
    res.status(201).json(rows[0]);
  });
});
