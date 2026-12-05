const $ = (id) => document.getElementById(id);
const SIGUIENTE = { recibido: 'recogido', recogido: 'lavando', lavando: 'listo', listo: 'entregado' };

async function api(path, method = 'GET', body) {
  const res = await fetch(path, {
    method,
    headers: body ? { 'Content-Type': 'application/json' } : undefined,
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || `HTTP ${res.status}`);
  return data;
}

function mensaje(texto, error = false) {
  $('mensaje').textContent = texto;
  $('mensaje').className = error ? 'error' : '';
}

// textContent evita inyeccion de HTML
function fila(valores) {
  const tr = document.createElement('tr');
  for (const v of valores) {
    const td = document.createElement('td');
    td.append(v);
    tr.append(td);
  }
  return tr;
}

function opciones(select, items, etiqueta) {
  const actual = select.value;
  select.replaceChildren(...items.map((i) => new Option(etiqueta(i), i.id)));
  if (items.some((i) => String(i.id) === actual)) select.value = actual;
}

async function cargar() {
  const [catalogo, clientes, pedidos] = await Promise.all([
    api('/api/catalogo/servicios'), api('/api/clientes'), api('/api/pedidos'),
  ]);
  $('info').textContent = `Lavandería a domicilio · pedidos ${pedidos.version} · pod ${pedidos.pod}`;
  $('servicios').replaceChildren(...catalogo.servicios.map((s) => fila([s.nombre, s.unidad, `S/ ${s.precio.toFixed(2)}`])));
  opciones($('sel-servicio'), catalogo.servicios, (s) => `${s.nombre} (S/ ${s.precio.toFixed(2)} por ${s.unidad})`);
  opciones($('sel-cliente'), clientes.clientes, (c) => `${c.nombre} - ${c.direccion}`);
  $('pedidos').replaceChildren(...pedidos.pedidos.map((p) => {
    let accion = '';
    if (SIGUIENTE[p.estado]) {
      accion = document.createElement('button');
      accion.textContent = `Pasar a ${SIGUIENTE[p.estado]}`;
      accion.onclick = () => ejecutar(
        () => api(`/api/pedidos/${p.id}/estado`, 'PATCH', { estado: SIGUIENTE[p.estado] }),
        `Pedido ${p.id} actualizado`,
      );
    }
    return fila([p.id, p.cliente_nombre, p.servicio_nombre, p.cantidad, `S/ ${p.total.toFixed(2)}`, p.estado, accion]);
  }));
}

async function ejecutar(accion, ok) {
  try {
    await accion();
    await cargar();
    mensaje(ok);
  } catch (err) {
    mensaje(err.message, true);
  }
}

function formulario(id, path, ok, numericos = []) {
  $(id).addEventListener('submit', (event) => {
    event.preventDefault();
    const form = event.target;
    const body = Object.fromEntries(new FormData(form));
    for (const campo of numericos) body[campo] = Number(body[campo]);
    ejecutar(async () => { await api(path, 'POST', body); form.reset(); }, ok);
  });
}

formulario('form-cliente', '/api/clientes', 'Cliente registrado');
formulario('form-servicio', '/api/catalogo/servicios', 'Servicio agregado', ['precio']);
formulario('form-pedido', '/api/pedidos', 'Pedido creado', ['cliente_id', 'servicio_id', 'cantidad']);
cargar().catch((err) => mensaje(`No se pudo cargar (${err.message})`, true));
