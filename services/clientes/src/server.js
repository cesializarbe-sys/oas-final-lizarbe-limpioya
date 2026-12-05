'use strict';
// clientes: unica responsabilidad, los datos de contacto y direccion de cada cliente
const { createService, httpError, text, positiveId } = require('./lib');

const COLUMNS = 'id, nombre, telefono, direccion';

createService('clientes', (app, { pool }) => {
  app.get('/api/clientes', async (req, res) => {
    const { rows } = await pool.query(`SELECT ${COLUMNS} FROM clientes ORDER BY id DESC LIMIT 100`);
    res.json({ clientes: rows });
  });

  app.get('/api/clientes/:id', async (req, res) => {
    const { rows } = await pool.query(`SELECT ${COLUMNS} FROM clientes WHERE id = $1`, [positiveId(req.params.id)]);
    if (!rows.length) throw httpError(404, 'Cliente no encontrado');
    res.json(rows[0]);
  });

  app.post('/api/clientes', async (req, res) => {
    const nombre = text(req.body?.nombre, 'nombre');
    const telefono = text(req.body?.telefono, 'telefono', 15);
    const direccion = text(req.body?.direccion, 'direccion', 200);
    if (!/^\+?[0-9 ]{6,15}$/.test(telefono)) throw httpError(400, 'telefono no es valido');
    const { rows } = await pool.query(
      `INSERT INTO clientes (nombre, telefono, direccion) VALUES ($1, $2, $3) RETURNING ${COLUMNS}`,
      [nombre, telefono, direccion],
    );
    res.status(201).json(rows[0]);
  });
});
