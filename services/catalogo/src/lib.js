'use strict';
const fs = require('fs');
const express = require('express');
const { Pool } = require('pg');

// Arranque comun: configuracion por variables de entorno, logs JSON, salud y apagado ordenado
function createService(name, register) {
  const version = process.env.APP_VERSION || 'dev';
  const log = (level, msg, extra = {}) =>
    console.log(JSON.stringify({ time: new Date().toISOString(), level, service: name, version, msg, ...extra }));

  const pool = new Pool({
    host: process.env.DB_HOST,
    port: Number(process.env.DB_PORT || 5432),
    database: process.env.DB_NAME,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    max: Number(process.env.DB_POOL_MAX || 5),
    connectionTimeoutMillis: 3000,
    // RDS exige TLS; en local se deja desactivado
    ssl: process.env.DB_SSL === 'true' ? { ca: fs.readFileSync(process.env.DB_CA_FILE, 'utf8') } : false,
  });
  pool.on('error', (err) => log('error', 'conexion con la base de datos perdida', { error: err.message }));

  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '10kb' }));
  app.use((req, res, next) => {
    const start = Date.now();
    res.on('finish', () => {
      if (req.path.startsWith('/health')) return;
      log('info', 'request', { method: req.method, path: req.path, status: res.statusCode, ms: Date.now() - start });
    });
    next();
  });

  // Liveness: solo el proceso
  app.get('/health', (req, res) => res.json({ service: name, status: 'ok', version }));
  // Readiness: incluye la base de datos
  app.get('/health/ready', async (req, res) => {
    try {
      await pool.query('SELECT 1');
      res.json({ service: name, status: 'ready' });
    } catch (err) {
      log('warn', 'base de datos no disponible', { error: err.message });
      res.status(503).json({ service: name, status: 'not-ready' });
    }
  });

  register(app, { pool, log, version });

  app.use((req, res) => res.status(404).json({ error: 'Ruta no encontrada' }));
  app.use((err, req, res, _next) => {
    const status = err.status || 500;
    log('error', 'error en la peticion', { error: err.message, status });
    res.status(status).json({ error: err.expose ? err.message : 'Error interno' });
  });

  const server = app.listen(Number(process.env.PORT || 3000), () => log('info', 'servicio escuchando'));
  server.keepAliveTimeout = 65000;
  server.headersTimeout = 66000;

  const shutdown = () => {
    server.close(async () => { await pool.end(); process.exit(0); });
    setTimeout(() => process.exit(1), 10000).unref();
  };
  process.on('SIGTERM', shutdown);
  process.on('SIGINT', shutdown);
}

// Error que se puede mostrar al usuario
function httpError(status, message) {
  return Object.assign(new Error(message), { status, expose: true });
}

function text(value, field, max = 120) {
  const clean = typeof value === 'string' ? value.trim() : '';
  if (!clean || clean.length > max) throw httpError(400, `${field} es obligatorio (maximo ${max} caracteres)`);
  return clean;
}

function positiveId(value, field = 'id') {
  const id = Number(value);
  if (!Number.isInteger(id) || id < 1 || id > 2147483647) throw httpError(400, `${field} no es valido`);
  return id;
}

module.exports = { createService, httpError, text, positiveId };
