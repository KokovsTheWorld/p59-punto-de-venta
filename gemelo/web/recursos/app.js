/*  app.js — Interfaz del gemelo digital #59 (diseño de Google Stitch).

    Regla de arquitectura: aquí NO hay reglas de negocio. La interfaz solo
    consulta la API de Prolog y pinta lo que llega ya decidido y redactado:
      - textos (veredicto_texto, *_texto, texto de cada elemento de explicación),
      - montos ya formateados ({moneda, centavos, texto}: se usa solo «texto»),
      - estado_visual (correcto | advertencia | desconocido | critico) y gravedad.
    Ningún cálculo de dinero, umbral, tasa ni decisión vive en este archivo.
*/
'use strict';

const $vista = document.getElementById('vista');

// ---------------------------------------------------------------------------
// Estilos de Stitch (clases completas para que Tailwind las encuentre)
// ---------------------------------------------------------------------------

const ESTADO = {
  correcto: {
    caja: 'bg-light-correcto-container dark:bg-dark-correcto-container text-light-on-correcto-container dark:text-dark-on-correcto-container border border-light-correcto dark:border-dark-correcto',
    ico: 'check_circle',
  },
  advertencia: {
    caja: 'bg-light-advertencia-container dark:bg-dark-advertencia-container text-light-on-advertencia-container dark:text-dark-on-advertencia-container border border-light-advertencia dark:border-dark-advertencia',
    ico: 'warning',
  },
  desconocido: {
    caja: 'bg-light-duda-container dark:bg-dark-duda-container text-light-on-duda-container dark:text-dark-on-duda-container border-2 border-dashed border-light-duda dark:border-dark-duda',
    ico: 'help',
  },
  critico: {
    caja: 'bg-light-critico-container dark:bg-dark-critico-container text-light-on-critico-container dark:text-dark-on-critico-container border border-light-critico dark:border-dark-critico',
    ico: 'error',
  },
};

// Tipo de conocimiento de cada elemento de la explicación.
const CLASE = {
  sabido: { titulo: 'Sabido', ico: 'description',
    caja: 'bg-light-sabido-container dark:bg-dark-sabido-container text-light-on-sabido-container dark:text-dark-on-sabido-container border border-light-sabido dark:border-dark-sabido' },
  inferido: { titulo: 'Inferido', ico: 'settings',
    caja: 'bg-light-inferido-container dark:bg-dark-inferido-container text-light-on-inferido-container dark:text-dark-on-inferido-container border border-light-inferido dark:border-dark-inferido' },
  desconocido: { titulo: 'No se sabe', ico: 'help',
    caja: 'bg-light-duda-container dark:bg-dark-duda-container text-light-on-duda-container dark:text-dark-on-duda-container border-2 border-dashed border-light-duda dark:border-dark-duda' },
  regla: { titulo: 'Reglas', ico: 'account_tree',
    caja: 'bg-light-surface-container dark:bg-dark-surface-container text-light-on-surface dark:text-dark-on-surface border border-light-outline-variant dark:border-dark-outline-variant' },
  condicion: { titulo: 'Condiciones', ico: 'fact_check',
    caja: 'bg-light-surface-container-low dark:bg-dark-surface-container-low text-light-on-surface dark:text-dark-on-surface border border-light-outline-variant dark:border-dark-outline-variant' },
  falta: { titulo: 'Falta', ico: 'key',
    caja: 'bg-light-secondary-container dark:bg-dark-secondary-container text-light-on-secondary-container dark:text-dark-on-secondary-container border border-light-outline-variant dark:border-dark-outline-variant' },
  riesgo: { titulo: 'Riesgos', ico: 'balance',
    caja: 'bg-light-advertencia-container dark:bg-dark-advertencia-container text-light-on-advertencia-container dark:text-dark-on-advertencia-container border border-light-advertencia dark:border-dark-advertencia' },
};

// Un valor de tres valores que ya calculó Prolog -> su estilo.
const VALOR3 = { si: 'correcto', no: 'advertencia', no_se_sabe: 'desconocido' };

const TIPO_PREGUNTA = {
  decision: 'bg-light-secondary-container dark:bg-dark-secondary-container text-light-on-secondary-container dark:text-dark-on-secondary-container',
  explicacion: 'bg-light-inferido-container dark:bg-dark-inferido-container text-light-on-inferido-container dark:text-dark-on-inferido-container',
  todas_las_respuestas: 'bg-light-duda-container dark:bg-dark-duda-container text-light-on-duda-container dark:text-dark-on-duda-container',
  pregunta_al_reves: 'bg-light-surface-container-high dark:bg-dark-surface-container-high text-light-on-surface dark:text-dark-on-surface',
  hipotesis: 'bg-light-secondary-container dark:bg-dark-secondary-container text-light-on-secondary-container dark:text-dark-on-secondary-container',
};

const TARJETA = 'rounded-lg bg-light-surface-container-lowest dark:bg-dark-surface-container-lowest border border-light-outline-variant dark:border-dark-outline-variant';
const SUAVE = 'text-light-on-surface-variant dark:text-dark-on-surface-variant';
const ENLACE = 'font-mono text-light-primary dark:text-dark-primary hover:underline';
const BORDE = 'border-light-outline-variant dark:border-dark-outline-variant';
const DIVIDE = 'divide-y divide-light-outline-variant dark:divide-dark-outline-variant';
const CABECERA_TABLA = 'border-b border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-low';
const TH = 'px-gutter-md py-gutter-sm font-label text-label-md text-light-on-surface-variant dark:text-dark-on-surface-variant';
const TD = 'px-gutter-md py-gutter-sm';
const BOTON = 'inline-flex items-center justify-center gap-gutter-xs px-gutter-md py-gutter-xs rounded bg-light-primary-container dark:bg-dark-primary-container text-light-on-primary-container dark:text-dark-on-primary-container font-label text-label-lg shrink-0';
const BOTON_SEC = 'inline-flex items-center justify-center gap-gutter-xs px-gutter-md py-gutter-xs rounded bg-light-secondary-container dark:bg-dark-secondary-container text-light-on-secondary-container dark:text-dark-on-secondary-container font-label text-label-lg';
const CHIP = 'inline-flex items-center gap-gutter-xs px-gutter-sm py-gutter-xs rounded-sm font-label text-label-md';
const NAV_ACTIVO = 'px-gutter-md py-gutter-xs rounded bg-light-primary-container dark:bg-dark-primary-container text-light-on-primary-container dark:text-dark-on-primary-container font-label text-label-lg';
const NAV_INACTIVO = 'px-gutter-md py-gutter-xs rounded text-light-on-surface-variant dark:text-dark-on-surface-variant hover:bg-light-surface-container dark:hover:bg-dark-surface-container font-label text-label-lg transition-colors duration-state-change';
const MOVIL_ACTIVO = 'py-gutter-sm flex flex-col items-center gap-0.5 text-light-primary dark:text-dark-primary font-label text-label-md';
const MOVIL_INACTIVO = 'py-gutter-sm flex flex-col items-center gap-0.5 text-light-on-surface-variant dark:text-dark-on-surface-variant font-label text-label-md';

// ---------------------------------------------------------------------------
// Utilidades de presentación
// ---------------------------------------------------------------------------

const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

// Texto de un valor tal como lo redactó Prolog.
function tx(v) {
  if (v === null || v === undefined) return '—';
  if (Array.isArray(v)) return v.length ? v.map(tx).join(', ') : 'ninguno';
  if (typeof v === 'object') return v.texto ?? v.termino ?? '—';
  return String(v);
}
// Texto de un campo: «<campo>_texto» si Prolog lo redactó, si no el valor.
const campo = (obj, k) => (obj && obj[k + '_texto'] !== undefined ? obj[k + '_texto'] : tx(obj ? obj[k] : undefined));

const ico = (nombre, px = 18) => `<span class="material-symbols-outlined shrink-0 text-[${px}px]" aria-hidden="true">${nombre}</span>`;

function insignia(estado, texto, grande = false) {
  const e = ESTADO[estado] || ESTADO.desconocido;
  const tam = grande ? 'px-gutter-md py-gutter-xs rounded font-label text-label-lg' : 'px-gutter-sm py-0.5 rounded-sm font-label text-label-md';
  return `<span role="status" class="w-fit inline-flex items-center gap-gutter-xs ${tam} ${e.caja}">${ico(e.ico, grande ? 18 : 14)}<span>${esc(texto)}</span></span>`;
}

function seccion(titulo, cuerpo, extra = '') {
  return `<section class="${TARJETA} overflow-hidden">
    <header class="px-gutter-md py-gutter-sm ${CABECERA_TABLA} flex items-center justify-between gap-gutter-sm flex-wrap">
      <h3 class="font-headline text-title-lg">${titulo}</h3>${extra}
    </header>
    <div class="p-gutter-md flex flex-col gap-gutter-sm">${cuerpo}</div>
  </section>`;
}

const lista = (items, vacio = 'Ninguno.') => (items.length
  ? `<ol class="list-decimal list-inside flex flex-col gap-gutter-xs font-body text-body-md ${SUAVE}">${items.map((i) => `<li>${esc(i)}</li>`).join('')}</ol>`
  : `<p class="font-body text-body-md ${SUAVE}">${esc(vacio)}</p>`);

const enlaceEntidad = (id, tipo) => `<a class="${ENLACE}" href="#/${tipo === 'turno' ? 'cortes' : 'tickets'}/${esc(id)}">${esc(id)}</a>`;

async function api(ruta) {
  const r = await fetch(ruta, { headers: { Accept: 'application/json' } });
  const j = await r.json().catch(() => ({ mensaje: `Respuesta no válida (${r.status})` }));
  if (!r.ok) throw new Error(j.mensaje || `Error ${r.status}`);
  return j;
}

function pintaError(e) {
  $vista.innerHTML = `<section class="rounded-lg p-gutter-md ${ESTADO.critico.caja} flex items-start gap-gutter-sm">
    ${ico('error', 20)}<div><h2 class="font-headline text-title-lg">No se pudo consultar al gemelo</h2>
    <p class="font-body text-body-md">${esc(e.message)}</p>
    <p class="font-body text-body-md">¿Está corriendo <code class="font-mono">swipl servidor.pl</code>?</p></div></section>`;
}

const titulo = (t, sub = '') => `<div><h2 class="font-headline text-headline-lg">${t}</h2>${sub ? `<p class="font-body text-body-md ${SUAVE}">${sub}</p>` : ''}</div>`;

// ---------------------------------------------------------------------------
// 1. Tablero general
// ---------------------------------------------------------------------------

async function vistaTablero() {
  const [estado, cajas, tickets] = await Promise.all([api('/api/estado'), api('/api/cajas'), api('/api/tickets')]);
  const porTicket = Object.fromEntries(tickets.tickets.map((t) => [t.ticket, t]));
  const c = estado.conteos;
  const n = (v) => (Array.isArray(v) ? v.length : v);
  const kpis = [
    ['Sucursales', c.sucursales], ['Cajas', c.cajas], ['Turnos', c.turnos], ['Tickets', c.tickets],
    ['Ocurridas', c.ventas_ocurridas, 'correcto'], ['En duda', c.ventas_dudosas, 'desconocido'],
    ['No ocurridas', c.ventas_no_ocurridas, 'advertencia'], ['Cortes pend.', c.cortes_pendientes, 'desconocido'],
    ['No cuadran', c.cortes_que_no_cuadran, 'critico'],
  ];
  const kpi = ([etq, v, est]) => {
    const caja = est ? ESTADO[est].caja : `bg-light-surface-container-lowest dark:bg-dark-surface-container-lowest border ${BORDE}`;
    const ids = Array.isArray(v) && v.length ? `<span class="font-mono text-mono-sm">${esc(v.join(' · '))}</span>` : '';
    return `<div class="rounded-lg ${caja} p-gutter-md flex flex-col justify-between gap-gutter-xs">
      <span class="font-label text-label-md flex items-center gap-gutter-xs">${est ? ico(ESTADO[est].ico, 15) : ''}<span>${etq}</span></span>
      <span class="font-headline text-headline-md tabular-nums">${n(v)}</span>${ids}</div>`;
  };

  const filaTicket = (id) => {
    const t = porTicket[id];
    const critica = t.situaciones.find((s) => s.gravedad === 'critico');
    return `<li class="pt-gutter-xs flex flex-wrap items-center justify-between gap-gutter-sm">
      <a href="#/tickets/${esc(id)}" class="${ENLACE} text-mono-md">${esc(id)}</a>
      <span class="font-mono text-mono-sm tabular-nums">${esc(tx(t.total_registrado))}</span>
      <span class="flex flex-wrap gap-gutter-xs">${insignia(t.estado_visual, t.venta_texto)}${critica ? insignia('critico', critica.situacion_texto) : ''}</span>
    </li>`;
  };

  const tarjetaCaja = (caja) => {
    const actual = caja.turnos.find((tu) => tu.turno === caja.turno_actual) || caja.turnos[caja.turnos.length - 1];
    const otros = caja.turnos.filter((tu) => tu !== actual);
    return `<div class="rounded border ${BORDE} bg-light-surface-container-low dark:bg-dark-surface-container-low p-gutter-md flex flex-col gap-gutter-sm">
      <div class="flex items-start justify-between gap-gutter-sm">
        <div><p class="font-title text-title-md">Caja ${esc(caja.caja)}</p>
          <p class="font-mono text-mono-sm ${SUAVE}">Turno ${esc(actual.turno)} · Cajero: ${esc(actual.cajero)}</p></div>
        <a href="#/cortes/${esc(actual.turno)}">${insignia(actual.estado_visual, actual.corte_texto)}</a>
      </div>
      <ul class="flex flex-col gap-gutter-xs ${DIVIDE}">${actual.tickets.map(filaTicket).join('') || `<li class="font-body text-body-md ${SUAVE}">Sin tickets.</li>`}</ul>
      ${otros.map((tu) => `<p class="font-body text-body-md ${SUAVE} flex flex-wrap items-center gap-gutter-xs">Turno anterior <a class="${ENLACE}" href="#/cortes/${esc(tu.turno)}">${esc(tu.turno)}</a> (${esc(tu.cajero)}, ${esc(campo(tu, 'cierre'))}): ${insignia(tu.estado_visual, tu.corte_texto)} · tickets: ${tu.tickets.map((id) => `<a class="${ENLACE}" href="#/tickets/${esc(id)}">${esc(id)}</a>`).join(' ') || 'ninguno'}</p>`).join('')}
    </div>`;
  };

  const sucursal = (s) => `<article class="${TARJETA} p-gutter-md flex flex-col gap-gutter-md">
    <header class="flex items-center justify-between gap-gutter-sm border-b ${BORDE} pb-gutter-sm">
      <h4 class="font-headline text-title-lg">${esc(s.nombre)}</h4>
      <span class="${CHIP} bg-light-secondary-container dark:bg-dark-secondary-container text-light-on-secondary-container dark:text-dark-on-secondary-container">Zona: ${esc(campo(s, 'zona'))}</span>
    </header>
    <div class="grid grid-cols-1 md:grid-cols-2 gap-gutter-md">${s.cajas.map(tarjetaCaja).join('')}</div>
  </article>`;

  const alerta = (a) => {
    const e = ESTADO[a.gravedad] || ESTADO.desconocido;
    return `<a href="#/${a.tipo === 'turno' ? 'cortes' : 'tickets'}/${esc(a.entidad)}" class="rounded-lg ${e.caja} p-gutter-md flex items-center justify-between gap-gutter-md hover:opacity-90 transition-opacity duration-state-change">
      <div class="flex items-start gap-gutter-sm">${ico(e.ico, 20)}<div>
        <h4 class="font-title text-title-md">${esc(a.entidad)} · ${esc(a.situacion_texto)}</h4>
        <p class="font-body text-body-md">${esc(a.detalle)}</p></div></div>
      ${ico('arrow_forward', 18)}</a>`;
  };

  $vista.innerHTML = `
    <div class="flex flex-col md:flex-row md:items-center md:justify-between gap-gutter-md">
      ${titulo('Tablero de auditoría', 'Estado que deduce el modelo lógico en Prolog. Cada número y cada estado vienen de una regla del gemelo.')}
      <div class="flex flex-wrap items-center gap-gutter-sm">${['sabido', 'inferido', 'desconocido'].map((k) => `<span class="${CHIP} ${CLASE[k].caja}">${ico(CLASE[k].ico, 15)}${CLASE[k].titulo}</span>`).join('')}</div>
    </div>
    <section aria-label="Resumen de conteos"><div class="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-9 gap-gutter-sm">${kpis.map(kpi).join('')}</div></section>
    <div class="grid grid-cols-1 lg:grid-cols-12 gap-gutter-lg items-start">
      <section class="lg:col-span-7 flex flex-col gap-gutter-md" aria-label="Sucursales y cajas">
        <h3 class="font-headline text-headline-md">Sucursales y cajas</h3>${cajas.map(sucursal).join('')}</section>
      <section class="lg:col-span-5 flex flex-col gap-gutter-md" aria-label="Alertas ordenadas por gravedad">
        <div class="flex items-center justify-between gap-gutter-sm"><h3 class="font-headline text-headline-md">Alertas</h3>
          <span class="font-label text-label-md ${SUAVE}">Ordenadas por gravedad (la decide Prolog)</span></div>
        <div class="flex flex-col gap-gutter-sm">${estado.alertas.map(alerta).join('')}</div></section>
    </div>`;
}

// ---------------------------------------------------------------------------
// Lista de tickets
// ---------------------------------------------------------------------------

async function vistaTickets() {
  const { tickets } = await api('/api/tickets');
  const fila = (t) => `<tr>
    <td class="${TD}"><a class="${ENLACE}" href="#/tickets/${esc(t.ticket)}">${esc(t.ticket)}</a></td>
    <td class="${TD} font-body text-body-md">${esc(t.sucursal_nombre)}</td>
    <td class="${TD} font-mono text-mono-md">${esc(t.caja)} · ${esc(t.turno)}</td>
    <td class="${TD} font-mono text-mono-md tabular-nums">${esc(tx(t.abierto_en))}</td>
    <td class="${TD} font-mono text-mono-md tabular-nums text-right">${esc(tx(t.total_registrado))}</td>
    <td class="${TD}">${insignia(t.estado_visual, t.venta_texto)}</td>
    <td class="${TD}"><div class="flex flex-wrap gap-gutter-xs">${t.situaciones.filter((s) => s.situacion !== 'venta_ocurrida').map((s) => insignia(s.gravedad, s.situacion_texto)).join('')}</div></td>
  </tr>`;
  $vista.innerHTML = `${titulo('Tickets', 'Venta y situaciones deducidas para cada ticket del escenario.')}
    <div class="${TARJETA} overflow-x-auto"><table class="w-full border-collapse text-left">
      <thead><tr class="${CABECERA_TABLA}">${['Ticket', 'Sucursal', 'Caja · turno', 'Abierto', 'Total impreso', 'Venta', 'Situaciones'].map((h) => `<th class="${TH}">${h}</th>`).join('')}</tr></thead>
      <tbody class="${DIVIDE}">${tickets.map(fila).join('')}</tbody></table></div>`;
}

// ---------------------------------------------------------------------------
// 2. Detalle de ticket
// ---------------------------------------------------------------------------

function tablaPartidas(ps) {
  return `<div class="overflow-x-auto"><table class="w-full border-collapse text-left">
    <thead><tr class="${CABECERA_TABLA}"><th class="${TH}">Producto</th><th class="${TH} text-right">Cant.</th><th class="${TH} text-right">Precio</th><th class="${TH} text-right">Descuento</th><th class="${TH} text-right">Base</th></tr></thead>
    <tbody class="${DIVIDE} tabular-nums">${ps.map((p) => `<tr>
      <td class="${TD} font-body text-body-md">${esc(p.nombre)} <span class="font-mono text-mono-sm ${SUAVE}">${esc(p.producto)}</span></td>
      <td class="${TD} font-mono text-mono-md text-right">${esc(p.cantidad)}</td>
      <td class="${TD} font-mono text-mono-md text-right">${esc(tx(p.precio))}</td>
      <td class="${TD} font-mono text-mono-md text-right">${esc(tx(p.descuento))}</td>
      <td class="${TD} font-mono text-mono-md text-right">${esc(tx(p.base))}</td></tr>`).join('')}</tbody></table></div>`;
}

function bloqueDescuentos(d) {
  const ap = d.datos.aplicados.map((a) => `<div class="rounded p-gutter-sm ${ESTADO.correcto.caja} flex items-start justify-between gap-gutter-sm">
      <div class="flex items-start gap-gutter-sm">${ico('check_circle', 18)}<div>
        <p class="font-label text-label-lg"><span class="font-mono">${esc(a.promocion)}</span> · ${esc(a.porcentaje)} % sobre ${esc(tx(a.sobre))} (${esc(a.partida)})</p>
        <p class="font-body text-body-md">Aplicado: −${esc(tx(a.monto))} · Autoridad: ${esc(campo(a, 'autoridad'))}</p></div></div>
      <span class="font-label text-label-md shrink-0">Aplicado</span></div>`);
  const de = d.datos.descartados.map((x) => {
    const duda = x.estado === 'no_se_sabe';
    const caja = duda ? ESTADO.desconocido.caja : `border ${BORDE} bg-light-surface-container dark:bg-dark-surface-container`;
    return `<div class="rounded p-gutter-sm ${caja} flex flex-col gap-gutter-xs">
      <div class="flex items-center justify-between gap-gutter-sm">
        <p class="font-label text-label-lg ${duda ? '' : 'line-through'} ${SUAVE}"><span class="font-mono">${esc(x.promocion)}</span> en ${esc(x.partida)}${x.porcentaje !== undefined ? ` (${esc(x.porcentaje)} %, capturó ${esc(x.capturo)})` : ''}</p>
        <span class="font-label text-label-md ${SUAVE}">${duda ? 'No se sabe' : 'Descartado'}</span></div>
      <p class="font-body text-body-md ${SUAVE}">Razón: ${esc(tx(x.razon))}</p>
      <p class="font-body text-body-md flex items-center gap-gutter-xs">${ico('key', 16)}<span>Qué falta: ${esc(campo(x, 'que_falta'))} · Quién puede: ${esc(campo(x, 'quien_puede'))}</span></p>
      ${x.sospechosa === 'si' ? insignia('critico', 'Captura sospechosa') : ''}</div>`;
  });
  return seccion('Descuentos', ap.concat(de).join('') + `<p class="font-body text-body-md ${SUAVE}">Base gravable: <span class="font-mono">${esc(tx(d.datos.base_gravable))}</span> · Orden: ${esc(tx(d.datos.orden_de_aplicacion_texto))}</p>`,
    `<span class="font-label text-label-md ${SUAVE}">${d.datos.aplicados.length} aplicado(s) · ${d.datos.descartados.length} descartado(s)</span>`);
}

function bloqueTasa(d) {
  const x = d.datos;
  if (d.veredicto === 'no_aplica') return seccion('Impuestos', `<p class="font-body text-body-md">${esc(campo(x, 'motivo'))}.</p>`, insignia(d.estado_visual, d.veredicto_texto));
  const filas = x.desgloses.map((g) => `<tr>
      <td class="${TD} font-mono text-mono-md">${esc(g.tasa)} %</td>
      <td class="${TD} font-mono text-mono-md text-right">${esc(tx(g.total_por_partida))}</td>
      <td class="${TD} font-mono text-mono-md text-right">${esc(tx(g.total_por_total))}</td>
      <td class="${TD} font-mono text-mono-md text-right">${esc(g.diferencia_centavos)}</td></tr>`).join('');
  return seccion('Impuestos', `
    <dl class="grid grid-cols-1 sm:grid-cols-2 gap-gutter-xs font-body text-body-md">
      <dt class="${SUAVE}">Tasa</dt><dd>${esc(tx(x.tasa))}</dd>
      <dt class="${SUAVE}">Zona</dt><dd>${esc(campo(x, 'zona'))}</dd>
      <dt class="${SUAVE}">Abierto</dt><dd class="font-mono">${esc(tx(x.abierto_en))}</dd>
      <dt class="${SUAVE}">Instante que decide la tasa</dt><dd class="font-mono">${esc(tx(x.instante_de_la_venta))}</dd>
      <dt class="${SUAVE}">¿Cruza un cambio de vigencia?</dt><dd>${esc(campo(x, 'cruza_cambio_de_vigencia'))}</dd>
      <dt class="${SUAVE}">Total que imprimió la caja</dt><dd class="font-mono">${esc(tx(x.total_cobrado))} (corresponde a: ${esc(tx(x.cobrado_corresponde_a_la_tasa))} %)</dd>
    </dl>
    <div class="overflow-x-auto rounded border ${BORDE}"><table class="w-full border-collapse text-left tabular-nums">
      <thead><tr class="${CABECERA_TABLA}"><th class="${TH}">Tasa</th><th class="${TH} text-right">Redondeo por partida</th><th class="${TH} text-right">Redondeo por total</th><th class="${TH} text-right">Diferencia (centavos)</th></tr></thead>
      <tbody class="${DIVIDE}">${filas}</tbody></table></div>
    <p class="font-body text-body-md ${SUAVE}">Método oficial: ${esc(campo(x, 'metodo_oficial'))}.</p>`, insignia(d.estado_visual, d.veredicto_texto));
}

function bloquePagos(f) {
  const pagos = f.pagos.map((p) => `<div class="rounded border ${BORDE} p-gutter-sm">
      <p class="font-label text-label-md ${SUAVE}">${esc(campo(p, 'forma'))}</p>
      <p class="font-headline text-title-lg font-mono tabular-nums">${esc(tx(p.monto))}</p></div>`).join('');
  const vuelto = f.vuelto.length ? `<p class="font-body text-body-md ${SUAVE}">Vuelto entregado: <span class="font-mono">${esc(f.vuelto.map((v) => tx(v.monto)).join(', '))}</span></p>` : '';
  const claves = f.intentos_de_cobro.map((k) => {
    const nueva = k.clave_del_ticket === 'no';
    return `<div class="rounded p-gutter-sm flex flex-col gap-gutter-xs ${nueva ? ESTADO.advertencia.caja : `border ${BORDE}`}">
      <div class="flex items-center justify-between gap-gutter-sm flex-wrap"><span class="font-mono text-mono-md font-semibold">Clave ${esc(k.clave)}</span>
        <span class="${CHIP} ${CLASE.inferido.caja}">${ico('settings', 14)}${esc(k.lectura)}</span></div>
      <p class="font-body text-body-md">Desenlace: ${esc(campo(k, 'estado'))} · Envíos: ${k.envios.map((e) => `<span class="font-mono">${esc(e.envio)}</span> (${esc(campo(e, 'estado'))})`).join(', ')}</p></div>`;
  }).join('');
  return seccion('Pagos e intentos de cobro', `
    <div class="grid grid-cols-1 sm:grid-cols-2 gap-gutter-sm">${pagos}</div>${vuelto}
    ${claves ? `<h4 class="font-label text-label-lg">Intentos de cobro agrupados por CLAVE</h4>${claves}` : ''}
    <div class="flex items-center justify-between gap-gutter-sm pt-gutter-sm border-t ${BORDE}">
      <span class="font-label text-label-lg">Estado de timbrado CFDI</span>
      <span class="${CHIP} ${CLASE.sabido.caja}">${esc(campo(f, 'timbrado'))}</span></div>`);
}

function bloqueCancelacion(d) {
  const x = d.datos;
  const dl = [
    ['Estado', campo(x, 'estado')], ['Pedida por', `${x.solicitada_por} en la caja ${x.caja_donde_se_pide}, ${tx(x.solicitada_en)}`],
    ['Turno original', `${x.turno_original} (cerrado: ${campo(x, 'turno_original_cerrado')}) — su corte no se modifica`],
    ['Se anota en el turno', x.turno_registro], ['Autorización requerida', campo(x, 'autorizacion_requerida')],
    ['Quién puede autorizar', tx(x.quien_puede_autorizar_texto || 'nadie')], ['Autorizó', campo(x, 'autorizada_por')],
    ['Tasa original', `${x.tasa_original} %`], ['Total original', tx(x.total_original)],
    ['Tipo de cambio original / de hoy', x.tipo_cambio_original ? `${tx(x.tipo_cambio_original)} / ${tx(x.tipo_cambio_hoy)}` : 'No aplica (sin dólares)'],
    ['Timbrado', campo(x, 'timbrado')],
  ];
  const reembolso = x.reembolso_debido.map((r) => `${campo(r, 'forma')}: ${tx(r.monto)} (${campo(r, 'como')})`);
  return seccion('Cancelación', `
    <dl class="grid grid-cols-1 sm:grid-cols-2 gap-gutter-xs font-body text-body-md">${dl.map(([k, v]) => `<dt class="${SUAVE}">${k}</dt><dd>${esc(v)}</dd>`).join('')}</dl>
    <h4 class="font-label text-label-lg">Reembolso que corresponde</h4>${lista(reembolso)}
    ${x.reembolso_registrado.length ? `<p class="font-body text-body-md">¿El reembolso registrado coincide? <strong>${esc(campo(x, 'reembolso_registrado_coincide'))}</strong></p>` : ''}
    <h4 class="font-label text-label-lg">Inventario que regresa</h4>${lista(x.inventario.map((i) => `${i.cantidad} × ${i.producto}`))}
    <h4 class="font-label text-label-lg">Paso fiscal</h4>${lista(x.fiscal_texto || [])}
    <p class="font-body text-body-md ${SUAVE}">Si el timbrado fuera distinto: ${esc(tx(x.fiscal_si_el_timbrado_fuera_distinto_texto))}.</p>`,
  insignia(d.estado_visual, d.veredicto_texto));
}

function bloqueFaltantes(items) {
  if (!items.length) return '';
  const fila = (i) => {
    if (i.clase === 'falta') return `<div class="rounded bg-light-surface-container-lowest dark:bg-dark-surface-container-lowest p-gutter-sm border border-light-duda dark:border-dark-duda">
      <p class="font-label text-label-lg">${esc(i.que)}</p><p class="font-body text-body-md ${SUAVE}">Quién puede darlo: <strong>${esc(i.quien)}</strong></p></div>`;
    if (i.clase === 'desconocido') return `<div class="rounded bg-light-surface-container-lowest dark:bg-dark-surface-container-lowest p-gutter-sm border border-light-duda dark:border-dark-duda">
      <p class="font-label text-label-lg">No se sabe: ${esc(i.pregunta)}</p><p class="font-body text-body-md ${SUAVE}">Lo resolvería: ${esc(i.evidencias.join('; '))}</p></div>`;
    return `<div class="rounded bg-light-surface-container-lowest dark:bg-dark-surface-container-lowest p-gutter-sm border ${BORDE}"><p class="font-body text-body-md">${esc(i.texto)}</p></div>`;
  };
  return `<section class="rounded-lg ${ESTADO.desconocido.caja} p-gutter-md flex flex-col gap-gutter-sm">
    <h3 class="font-headline text-title-lg flex items-center gap-gutter-xs">${ico('key', 20)}<span>Qué falta para resolverlo</span></h3>${items.map(fila).join('')}</section>`;
}

async function vistaTicket(id) {
  const f = await api(`/api/tickets/${encodeURIComponent(id)}`);
  const dec = Object.fromEntries(f.decisiones.map((d) => [d.decision.aspecto, d.decision]));
  const v = dec.venta;
  const sits = f.situaciones.filter((s) => s.situacion !== 'venta_ocurrida');
  const decisiones = f.decisiones.map(({ decision: d }) => `<div class="flex flex-col gap-gutter-xs border-t ${BORDE} pt-gutter-sm first:border-t-0 first:pt-0">
      <div class="flex items-center justify-between gap-gutter-sm flex-wrap"><span class="font-label text-label-lg">${esc(d.aspecto_texto)}</span>${insignia(d.estado_visual, d.veredicto_texto)}</div>
      ${lista(d.pasos.map((p) => p.texto), 'Sin pasos pendientes.')}
      <a class="w-fit font-label text-label-md text-light-primary dark:text-dark-primary hover:underline" href="#/explicacion/${esc(id)}/${esc(d.aspecto)}">Ver la explicación →</a></div>`).join('');
  $vista.innerHTML = `
    <section class="${TARJETA} p-gutter-md lg:p-gutter-lg flex flex-col lg:flex-row lg:items-center lg:justify-between gap-gutter-md">
      <div class="flex flex-col gap-gutter-xs">
        <div class="flex flex-wrap items-center gap-gutter-sm"><h2 class="font-headline text-headline-lg">Ticket ${esc(id)}</h2>
          ${insignia(v.estado_visual, `${v.veredicto_texto} — ${campo(v.datos, 'estado_proceso')}`, true)}</div>
        <p class="font-body text-body-md ${SUAVE} tabular-nums">${esc(f.sucursal_nombre)} · Caja <span class="font-mono">${esc(f.caja)}</span> · Turno <a class="${ENLACE}" href="#/cortes/${esc(f.turno)}">${esc(f.turno)}</a> · Cajero <span class="font-mono">${esc(f.cajero)}</span> · Abierto el <span class="font-mono">${esc(tx(f.abierto_en))}</span></p>
        <div class="flex flex-wrap gap-gutter-xs">${sits.map((s) => insignia(s.gravedad, s.situacion_texto)).join('')}</div>
      </div>
      <a href="#/explicacion/${esc(id)}/venta" class="inline-flex items-center justify-center gap-gutter-sm px-gutter-md py-gutter-sm rounded border ${BORDE} bg-light-surface-container-lowest dark:bg-dark-surface-container-lowest font-label text-label-lg hover:bg-light-surface-container dark:hover:bg-dark-surface-container shrink-0">${ico('account_tree')}<span>Ver explicación completa</span></a>
    </section>
    <div class="grid grid-cols-1 lg:grid-cols-12 gap-gutter-lg items-start">
      <div class="lg:col-span-7 flex flex-col gap-gutter-md">
        ${seccion('Partidas', tablaPartidas(f.partidas), `<span class="font-label text-label-md ${SUAVE}">${f.partidas.length} partida(s) · total impreso ${esc(tx(f.total_registrado))}</span>`)}
        ${dec.descuentos ? bloqueDescuentos(dec.descuentos) : ''}
        ${dec.tasa ? bloqueTasa(dec.tasa) : ''}
        ${bloquePagos(f)}
        ${dec.cancelacion ? bloqueCancelacion(dec.cancelacion) : ''}
      </div>
      <div class="lg:col-span-5 flex flex-col gap-gutter-md">
        <section class="${TARJETA} p-gutter-md flex flex-col gap-gutter-sm"><h3 class="font-headline text-title-lg">Decisión del gemelo</h3>${decisiones}</section>
        ${bloqueFaltantes(f.faltantes)}
        <section class="${TARJETA} p-gutter-md flex flex-col gap-gutter-sm"><h3 class="font-headline text-title-lg">Línea de tiempo de eventos</h3>
          <ul class="flex flex-col gap-gutter-sm border-l-2 ${BORDE} pl-gutter-md tabular-nums">${f.eventos.map((e) => `<li><span class="font-mono text-mono-sm ${SUAVE}">[${esc(tx(e.minuto))}]</span><p class="font-body text-body-md">${esc(e.descripcion)}</p></li>`).join('')}</ul></section>
      </div>
    </div>`;
}

// ---------------------------------------------------------------------------
// 3. Cortes
// ---------------------------------------------------------------------------

async function vistaCortes() {
  const { turnos } = await api('/api/turnos');
  $vista.innerHTML = `${titulo('Cortes de caja', 'Un corte por turno y por cajero. El esperado lo deduce el invariante del corte; nadie lo guarda.')}
    <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-gutter-md">${turnos.map((t) => `<a href="#/cortes/${esc(t.turno)}" class="${TARJETA} p-gutter-md flex flex-col gap-gutter-xs hover:bg-light-surface-container-low dark:hover:bg-dark-surface-container-low">
      <span class="font-mono text-mono-md font-semibold">${esc(t.turno)}</span>
      <span class="font-body text-body-md ${SUAVE}">Caja ${esc(t.caja)} · ${esc(t.cajero)} · ${esc(campo(t, 'cierre'))}</span>
      ${insignia(t.estado_visual, t.corte_texto)}</a>`).join('')}</div>`;
}

function tablaMoneda(m) {
  const filas = [
    ['Fondo inicial', m.fondo], ['+ Efectivo de ventas', m.entradas_por_ventas], ['− Vuelto calculado', m.vueltos_calculados],
    ['− Devoluciones', m.reembolsos], ['− Retiros', m.retiros],
  ];
  // «conciliada» la decide Prolog en tres valores; «no» se pinta como crítico.
  const estDif = m.conciliada === 'no' ? 'critico' : (VALOR3[m.conciliada] || 'desconocido');
  const sinExp = m.dentro_de_tolerancia === 'no' ? ESTADO.critico.caja : `border ${BORDE} bg-light-surface-container-low dark:bg-dark-surface-container-low`;
  return `<article class="${TARJETA} overflow-hidden flex flex-col">
    <header class="px-gutter-md py-gutter-sm ${CABECERA_TABLA} flex items-center justify-between"><h3 class="font-headline text-title-lg">${m.moneda === 'mxn' ? 'PESOS (MXN)' : 'DÓLARES (USD)'}</h3>
      <span class="font-label text-label-md ${SUAVE}">Se concilia por separado</span></header>
    <table class="w-full border-collapse text-left tabular-nums"><tbody class="${DIVIDE}">
      ${filas.map(([k, v]) => `<tr><td class="${TD} font-body text-body-md">${k}</td><td class="${TD} font-mono text-mono-md text-right">${esc(tx(v))}</td></tr>`).join('')}
      <tr class="bg-light-surface-container-low dark:bg-dark-surface-container-low font-semibold"><td class="${TD} font-label text-label-lg">= Esperado</td><td class="${TD} font-mono text-mono-md text-right">${esc(tx(m.esperado))}</td></tr>
      <tr><td class="${TD} font-body text-body-md">Contado en gaveta</td><td class="${TD} font-mono text-mono-md text-right">${esc(campo(m, 'contado'))}</td></tr>
      <tr class="${ESTADO[estDif].caja}"><td class="${TD} font-label text-label-lg">Diferencia</td><td class="${TD} font-mono text-mono-md text-right font-semibold">${esc(campo(m, 'diferencia'))}</td></tr>
    </tbody></table>
    <div class="p-gutter-md flex flex-col gap-gutter-xs">
      <h4 class="font-label text-label-lg">La diferencia se explica así</h4>
      ${m.causas.map((c) => `<div class="rounded p-gutter-sm flex items-center justify-between ${c.causa === 'venta_en_proceso' ? ESTADO.desconocido.caja : `border ${BORDE} bg-light-surface-container dark:bg-dark-surface-container`}">
        <span class="font-label text-label-lg">${esc(c.causa_texto)} (${c.tickets.map((t) => esc(t)).join(', ')})</span><span class="font-mono text-mono-md">${esc(tx(c.monto))}</span></div>`).join('')}
      <div class="rounded p-gutter-sm flex items-center justify-between ${sinExp}"><span class="font-label text-label-lg">Sin explicar (tolerancia ${esc(tx(m.tolerancia))})</span><span class="font-mono text-mono-md font-semibold">${esc(campo(m, 'sin_explicar'))}</span></div>
      <h4 class="font-label text-label-lg pt-gutter-xs">Movimientos</h4>
      <ul class="${DIVIDE} text-body-md tabular-nums">${m.movimientos.map((x) => `<li class="py-gutter-xs flex items-center justify-between gap-gutter-sm"><span>${x.ticket !== 'ninguno' ? `<a class="${ENLACE}" href="#/tickets/${esc(x.ticket)}">${esc(x.ticket)}</a> · ` : ''}${esc(x.tipo_texto)}</span><span class="font-mono">${esc(tx(x.monto))}</span></li>`).join('') || `<li class="${SUAVE}">Sin movimientos.</li>`}</ul>
    </div></article>`;
}

async function vistaCorte(id) {
  const [f, { turnos }] = await Promise.all([api(`/api/turnos/${encodeURIComponent(id)}`), api('/api/turnos')]);
  const d = f.decisiones[0].decision;
  const x = d.datos;
  const comp = typeof x.comparacion_en_una_moneda === 'object' ? x.comparacion_en_una_moneda : null;
  const rangos = Object.entries(f.conteo_que_cuadraria).map(([mon, r]) => `${mon.toUpperCase()}: entre ${tx(r.min)} y ${tx(r.max)}`);
  $vista.innerHTML = `
    <section class="${TARJETA} p-gutter-md lg:p-gutter-lg flex flex-col gap-gutter-md">
      <div class="flex flex-col lg:flex-row lg:items-center lg:justify-between gap-gutter-md">
        <div class="flex flex-col gap-gutter-xs"><h2 class="font-headline text-headline-lg">Corte del turno ${esc(id)} (caja ${esc(x.caja)})</h2>
          ${insignia(d.estado_visual, `${d.veredicto_texto} — ${campo(x, 'motivo')}`, true)}
          <p class="font-body text-body-md ${SUAVE}">Cajero ${esc(x.cajero)} · abrió ${esc(tx(x.apertura))} · turno ${esc(campo(x, 'turno'))}</p></div>
        <div class="flex flex-wrap gap-gutter-xs">${turnos.map((t) => `<a href="#/cortes/${esc(t.turno)}" class="${CHIP} ${t.turno === id ? 'bg-light-primary-container dark:bg-dark-primary-container text-light-on-primary-container dark:text-dark-on-primary-container' : 'bg-light-surface-container dark:bg-dark-surface-container'}">${esc(t.turno)}</a>`).join('')}</div>
      </div>
      <div class="grid grid-cols-1 md:grid-cols-2 gap-gutter-md">
        <div class="rounded border ${BORDE} bg-light-surface-container-low dark:bg-dark-surface-container-low p-gutter-md flex items-center gap-gutter-sm">${ico('lock', 24)}<div>
          <p class="font-label text-label-md ${SUAVE}">¿Se puede cerrar?</p><p class="font-headline text-title-lg">${esc(campo(x, 'puede_cerrarse'))}</p></div></div>
        <div class="rounded border ${BORDE} bg-light-surface-container-low dark:bg-dark-surface-container-low p-gutter-md flex items-center gap-gutter-sm">${ico('verified_user', 24)}<div>
          <p class="font-label text-label-md ${SUAVE}">¿El cajero puede irse?</p><p class="font-headline text-title-lg mayuscula-inicial">${esc(campo(x, 'cajero_puede_irse'))}</p></div></div>
      </div>
    </section>
    <section class="grid grid-cols-1 lg:grid-cols-2 gap-gutter-lg" aria-label="Conciliación por moneda">${x.por_moneda.map(tablaMoneda).join('')}</section>
    <div class="grid grid-cols-1 lg:grid-cols-12 gap-gutter-lg items-start">
      <div class="lg:col-span-7 flex flex-col gap-gutter-md">
        ${f.desenlaces_verificados.length ? seccion('Ventas en proceso: cada desenlace, evaluado como hipótesis', f.desenlaces_verificados.map((o) => `<div class="rounded border ${BORDE} p-gutter-sm flex flex-col gap-gutter-xs">
            <p class="font-body text-body-md">${esc(o.supuesto_texto)}:</p>
            <div class="flex flex-wrap gap-gutter-xs">${insignia(o.estado_visual, `Corte: ${o.corte_texto}`)}<span class="${CHIP} ${CLASE.sabido.caja}">Venta ${esc(o.ticket)}: ${esc(o.venta_texto)}</span></div>
            ${lista(o.pasos.map((p) => p.texto))}</div>`).join('')) : ''}
        ${seccion('Pasos', lista(d.pasos.map((p) => p.texto), 'Sin pasos pendientes.'))}
        ${seccion('Tickets del turno', `<ul class="${DIVIDE}">${f.detalle_tickets.map((t) => `<li class="py-gutter-xs flex items-center justify-between gap-gutter-sm"><a class="${ENLACE}" href="#/tickets/${esc(t.ticket)}">${esc(t.ticket)}</a><span class="font-mono text-mono-sm">${esc(tx(t.total_registrado))}</span>${insignia(t.estado_visual, t.venta_texto)}</li>`).join('') || `<li class="${SUAVE}">Sin tickets.</li>`}</ul>`)}
      </div>
      <div class="lg:col-span-5 flex flex-col gap-gutter-md">
        ${comp ? `<aside class="rounded-lg ${ESTADO.advertencia.caja} p-gutter-md flex items-start gap-gutter-sm">${ico('balance', 20)}<p class="font-body text-body-md tabular-nums">
          <strong>Comparación descartada:</strong> convertir todo a pesos al tipo de cambio del cierre (<span class="font-mono">${esc(tx(comp.tipo_de_cambio_del_cierre))}</span>) daría una diferencia de <span class="font-mono">${esc(tx(comp.diferencia_aparente))}</span>; la real es <span class="font-mono">${esc(tx(comp.diferencia_real))}</span>. La diferencia falsa (<span class="font-mono">${esc(tx(comp.diferencia_falsa))}</span>) sale de revaluar los dólares.</p></aside>` : ''}
        ${seccion('Conteo que haría cuadrar el corte', `<p class="font-body text-body-md">Misma relación del corte, consultada al revés (clpfd):</p>${lista(rangos)}`)}
        <a href="#/explicacion/${esc(id)}/corte" class="${BOTON_SEC} w-fit">${ico('account_tree')}<span>Ver la explicación del corte</span></a>
      </div>
    </div>`;
}

// ---------------------------------------------------------------------------
// 4. Panel de explicación lógica
// ---------------------------------------------------------------------------

function tarjetaItem(i) {
  const c = CLASE[i.clase] || CLASE.regla;
  let cuerpo = `<p class="font-body text-body-md">${esc(i.texto)}</p>`;
  if (i.clase === 'sabido' && i.minuto) cuerpo = `<p class="font-body text-body-md">${esc(i.texto)}</p>`;
  if (i.clase === 'inferido') {
    cuerpo += `<div class="border-t border-light-inferido dark:border-dark-inferido pt-gutter-xs mt-gutter-xs">
      <p class="font-mono text-mono-sm">Regla: ${esc(i.regla.id)}</p>
      ${i.apoyos ? `<p class="font-body text-body-md">Sostenido por: ${esc(i.apoyos.join(' · '))}</p>` : ''}</div>`;
  }
  if (i.clase === 'desconocido') cuerpo = `<p class="font-body text-body-md">No se sabe: ${esc(i.pregunta)}.</p><p class="font-body text-body-md font-semibold">Lo resolvería: ${esc(i.evidencias.join('; '))}.</p>`;
  return `<article class="rounded-lg ${c.caja} p-gutter-md flex flex-col gap-gutter-xs">
    <div class="flex items-center justify-between gap-gutter-sm"><span class="font-label text-label-md flex items-center gap-gutter-xs">${ico(c.ico, 15)}${c.titulo}</span>
      ${i.minuto ? `<span class="font-mono text-mono-sm tabular-nums">${esc(i.minuto.texto)}</span>` : ''}</div>${cuerpo}</article>`;
}

async function vistaExplicacion(entidad, aspecto) {
  const [{ tickets }, { turnos }] = await Promise.all([api('/api/tickets'), api('/api/turnos')]);
  if (!entidad) entidad = 't03';
  const r = await api(`/api/decidir/${encodeURIComponent(entidad)}`);
  const elegida = r.decisiones.find((d) => d.decision.aspecto === aspecto) || r.decisiones[0];
  const d = elegida.decision;
  const ex = elegida.explicacion;
  const de = (k) => ex.elementos.filter((i) => i.clase === k);
  const faltas = de('falta');

  const opciones = tickets.map((t) => `<option value="${esc(t.ticket)}" ${t.ticket === entidad ? 'selected' : ''}>Ticket ${esc(t.ticket)}</option>`)
    .concat(turnos.map((t) => `<option value="${esc(t.turno)}" ${t.turno === entidad ? 'selected' : ''}>Turno ${esc(t.turno)}</option>`)).join('');
  const opcAsp = r.decisiones.map((x) => `<option value="${esc(x.decision.aspecto)}" ${x.decision.aspecto === d.aspecto ? 'selected' : ''}>${esc(x.decision.aspecto_texto)}</option>`).join('');
  const contador = (k, etq) => (ex.resumen[k] ? `<span class="${CHIP} ${CLASE[k].caja}">${ico(CLASE[k].ico, 15)}<span>${etq}: ${ex.resumen[k]}</span></span>` : '');
  const columna = (k, etq, idp, visible) => `<div id="panel-${k}" class="${visible ? 'flex' : 'hidden lg:flex'} flex-col gap-gutter-sm">
    <h3 class="font-headline text-title-lg flex items-center gap-gutter-xs">${ico(CLASE[k].ico, 20)}<span>${etq}</span></h3>
    ${de(k).map(tarjetaItem).join('') || `<p class="font-body text-body-md ${SUAVE}">Nada en esta categoría.</p>`}</div>`;
  const condiciones = de('condicion');

  $vista.innerHTML = `
    <section class="${TARJETA} p-gutter-md flex flex-col gap-gutter-md">
      <div class="flex flex-col md:flex-row md:items-end justify-between gap-gutter-md">
        ${titulo('Panel de explicación lógica', 'Qué sabe el modelo, qué infirió y con qué regla, qué evidencia falta y a quién se le falla si se decide mal.')}
        <div class="grid grid-cols-2 gap-gutter-sm">
          <label class="flex flex-col gap-gutter-xs"><span class="font-label text-label-md ${SUAVE}">Entidad</span>
            <select id="sel-entidad" class="rounded border ${BORDE} bg-light-surface-container-low dark:bg-dark-surface-container-low font-mono text-mono-md px-gutter-sm py-gutter-xs">${opciones}</select></label>
          <label class="flex flex-col gap-gutter-xs"><span class="font-label text-label-md ${SUAVE}">Aspecto</span>
            <select id="sel-aspecto" class="rounded border ${BORDE} bg-light-surface-container-low dark:bg-dark-surface-container-low font-label text-label-lg px-gutter-sm py-gutter-xs">${opcAsp}</select></label>
        </div>
      </div>
      <div class="flex flex-wrap items-center gap-gutter-sm">${insignia(d.estado_visual, d.veredicto_texto, true)}<span class="font-body text-body-md ${SUAVE}">Pasos: ${esc(d.pasos.map((p) => p.texto).join(' · ') || 'ninguno')}</span></div>
      <div class="flex flex-wrap items-center gap-gutter-sm tabular-nums">${contador('sabido', 'Sabido')}${contador('inferido', 'Inferido')}${contador('desconocido', 'No se sabe')}${contador('regla', 'Reglas')}${contador('condicion', 'Condiciones')}${contador('riesgo', 'Riesgos')}${contador('falta', 'Falta')}</div>
      <div class="lg:hidden grid grid-cols-3 gap-gutter-xs border-t ${BORDE} pt-gutter-sm" role="tablist">
        <button type="button" data-pestana="sabido" class="py-gutter-xs px-gutter-sm rounded font-label text-label-md">Lo sabido</button>
        <button type="button" data-pestana="inferido" class="py-gutter-xs px-gutter-sm rounded font-label text-label-md">Lo inferido</button>
        <button type="button" data-pestana="desconocido" class="py-gutter-xs px-gutter-sm rounded font-label text-label-md">No se sabe</button>
      </div>
    </section>
    <section class="grid grid-cols-1 lg:grid-cols-3 gap-gutter-md items-start">
      ${columna('sabido', 'Lo sabido (hechos)', 'sabido', true)}${columna('inferido', 'Lo inferido (reglas)', 'inferido', false)}${columna('desconocido', 'Lo que no se sabe', 'desconocido', false)}
    </section>
    ${condiciones.length ? seccion('Condiciones evaluadas en tres valores', condiciones.map((c) => `<div class="flex items-start gap-gutter-sm">${insignia(VALOR3[c.valor] || 'desconocido', c.valor_texto)}<p class="font-body text-body-md">${esc(c.texto)}</p></div>`).join('')) : ''}
    <div class="grid grid-cols-1 lg:grid-cols-3 gap-gutter-lg items-start">
      <section class="${TARJETA} p-gutter-md flex flex-col gap-gutter-sm"><h3 class="font-headline text-title-lg">Reglas aplicadas</h3>
        <ul class="flex flex-col gap-gutter-xs ${DIVIDE}">${de('regla').map((i) => `<li class="pt-gutter-xs"><p class="font-mono text-mono-sm">${esc(i.regla.id)}</p><p class="font-body text-body-md ${SUAVE}">${esc(i.regla.texto)}</p></li>`).join('')}</ul></section>
      <section class="rounded-lg ${CLASE.riesgo.caja} p-gutter-md flex flex-col gap-gutter-sm"><h3 class="font-headline text-title-lg flex items-center gap-gutter-xs">${ico('balance', 20)}<span>A quién se le falla</span></h3>
        ${de('riesgo').map((i) => `<div class="rounded bg-light-surface-container-lowest dark:bg-dark-surface-container-lowest text-light-on-surface dark:text-dark-on-surface p-gutter-sm border border-light-advertencia dark:border-dark-advertencia">
          <p class="font-label text-label-lg">Si se decide «${esc(i.si_se_decide)}»:</p><p class="font-body text-body-md ${SUAVE}">Se le falla a: <strong>${esc(i.perjudicado)}</strong> — ${esc(i.consecuencia)}.</p></div>`).join('') || `<p class="font-body text-body-md">Sin riesgos registrados.</p>`}</section>
      <section class="${TARJETA} p-gutter-md flex flex-col gap-gutter-sm"><h3 class="font-headline text-title-lg flex items-center gap-gutter-xs">${ico('key', 20)}<span>Qué tendría que cambiar</span></h3>
        ${faltas.map((i, nf) => `<div class="rounded border ${BORDE} bg-light-surface-container-low dark:bg-dark-surface-container-low p-gutter-sm flex flex-col gap-gutter-sm">
          <p class="font-body text-body-md">Falta: <strong>${esc(i.que)}</strong> · Quién puede darlo: ${esc(i.quien)}</p>
          <div class="flex flex-wrap gap-gutter-xs">${Array.from({ length: i.alternativas }, (_, na) => `<button type="button" class="${BOTON_SEC}" data-falta="${nf}" data-alternativa="${na}">${ico('science')}<span>Probar como hipótesis${i.alternativas > 1 ? ` (${na + 1})` : ''}</span></button>`).join('')}</div></div>`).join('') || `<p class="font-body text-body-md ${SUAVE}">No falta nada para esta decisión.</p>`}
        <div id="resultado-hipotesis" class="flex flex-col gap-gutter-sm"></div></section>
    </div>`;

  document.getElementById('sel-entidad').onchange = (e) => { location.hash = `#/explicacion/${e.target.value}`; };
  document.getElementById('sel-aspecto').onchange = (e) => { location.hash = `#/explicacion/${entidad}/${e.target.value}`; };
  const pestanas = document.querySelectorAll('[data-pestana]');
  const marca = (k) => pestanas.forEach((b) => {
    const on = b.dataset.pestana === k;
    b.className = `py-gutter-xs px-gutter-sm rounded font-label text-label-md ${on ? 'bg-light-primary-container dark:bg-dark-primary-container text-light-on-primary-container dark:text-dark-on-primary-container' : 'bg-light-surface-container dark:bg-dark-surface-container'}`;
    const p = document.getElementById(`panel-${b.dataset.pestana}`);
    p.classList.toggle('hidden', !on); p.classList.toggle('flex', on);
  });
  pestanas.forEach((b) => { b.onclick = () => marca(b.dataset.pestana); });
  marca('sabido');
  document.querySelectorAll('[data-falta]').forEach((b) => {
    b.onclick = async () => {
      const caja = document.getElementById('resultado-hipotesis');
      caja.innerHTML = `<p class="font-body text-body-md ${SUAVE}">Evaluando hipótesis…</p>`;
      try {
        const h = await api(`/api/verificar?entidad=${encodeURIComponent(entidad)}&aspecto=${encodeURIComponent(d.aspecto)}&falta=${b.dataset.falta}&alternativa=${b.dataset.alternativa}`);
        caja.innerHTML = tablaHipotesis(h);
      } catch (e) { caja.innerHTML = insignia('critico', e.message); }
    };
  });
}

function tablaHipotesis(h) {
  return `<p class="font-body text-body-md">${esc(h.supuesto_texto)}</p>
    <div class="overflow-x-auto rounded border ${BORDE}"><table class="w-full border-collapse text-left">
      <thead><tr class="${CABECERA_TABLA}"><th class="${TH}">Entidad</th><th class="${TH}">Antes (real)</th><th class="${TH}">Después (hipótesis)</th></tr></thead>
      <tbody class="${DIVIDE}">${h.respuesta.map((f) => `<tr>
        <td class="${TD} font-body text-body-md">${esc(f.aspecto_texto)} de <span class="font-mono">${esc(f.entidad)}</span></td>
        <td class="${TD}">${insignia(f.antes_visual, f.antes_texto)}</td>
        <td class="${TD}">${f.cambia === 'si' ? insignia(f.despues_visual, `→ ${f.despues_texto}`) : `<span class="font-body text-body-md ${SUAVE}">sin cambio</span>`}</td></tr>`).join('')}</tbody></table></div>
    ${h.hechos_originales_intactos === 'si' ? insignia('correcto', 'Hechos originales intactos') : insignia('critico', 'Los hechos cambiaron')}`;
}

// ---------------------------------------------------------------------------
// 5. Preguntas al gemelo
// ---------------------------------------------------------------------------

function respuestaPregunta(n, r) {
  let extra = '';
  if (n === 3) extra = `<ul class="${DIVIDE}">${r.detalle.map((t) => `<li class="py-gutter-xs flex flex-wrap items-center gap-gutter-sm"><a class="${ENLACE}" href="#/tickets/${esc(t.ticket)}">${esc(t.ticket)}</a><span class="font-body text-body-md ${SUAVE}">caja ${esc(t.caja)} · ${esc(t.estado_texto)}</span></li>`).join('')}</ul>`;
  if (n === 4) extra = `<ul class="${DIVIDE}">${r.verificacion.map((v) => `<li class="py-gutter-xs flex flex-wrap items-center gap-gutter-sm"><span class="font-body text-body-md">Si ocurre «${esc(tx(v.cambio))}»:</span>${insignia(v.estado_visual, v.veredicto_resultante_texto)}</li>`).join('')}</ul>`;
  if (n === 5) {
    extra = tablaHipotesis({ supuesto_texto: `Supuestos: ${tx(r.supuestos)}`, respuesta: r.respuesta, hechos_originales_intactos: r.hechos_originales_intactos });
  }
  const ent = r.turno || r.ticket;
  const asp = r.decision ? r.decision.aspecto : '';
  const enlace = ent ? `<a href="#/explicacion/${esc(ent)}${asp ? `/${esc(asp)}` : ''}" class="w-fit font-label text-label-md text-light-primary dark:text-dark-primary hover:underline">Ver explicación completa →</a>` : '';
  return `<p class="font-headline text-title-md">${esc(r.respuesta_texto)}</p>${extra}
    <pre class="rounded bg-light-surface-container dark:bg-dark-surface-container p-gutter-sm font-mono text-mono-sm overflow-x-auto whitespace-pre-wrap">${esc(r.consulta)}</pre>${enlace}`;
}

async function vistaPreguntas(abrir) {
  const { preguntas } = await api('/api/preguntas');
  $vista.innerHTML = `${titulo('Preguntas al gemelo', 'Cinco consultas sobre el mismo modelo lógico en Prolog.')}
    <section class="flex flex-col gap-gutter-md" aria-label="Consultas del gemelo">${preguntas.map((p) => `<article class="${TARJETA} p-gutter-md flex flex-col gap-gutter-sm ${p.tipo === 'hipotesis' ? 'border-2 border-light-primary dark:border-dark-primary' : ''}">
      <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-gutter-sm"><div class="flex flex-col gap-gutter-xs">
        <span class="w-fit px-gutter-sm py-0.5 rounded-sm font-label text-label-md ${TIPO_PREGUNTA[p.tipo] || ''}">${esc(p.tipo_texto)}</span>
        <h3 class="font-headline text-title-lg">${p.numero}. ${esc(p.pregunta)}</h3></div>
        <button type="button" class="${BOTON}" data-pregunta="${p.numero}">Preguntar</button></div>
      <div id="resp-${p.numero}" class="hidden pt-gutter-sm border-t ${BORDE} flex-col gap-gutter-sm"></div></article>`).join('')}</section>
    <footer class="rounded bg-light-surface-container dark:bg-dark-surface-container border ${BORDE} px-gutter-md py-gutter-sm text-center">
      <p class="font-body text-body-md ${SUAVE}">Las cinco preguntas usan las mismas reglas (decide/3, faltante/3, suponiendo/2); ninguna tiene una función propia.</p></footer>`;
  const pregunta = async (n) => {
    const caja = document.getElementById(`resp-${n}`);
    if (!caja) return;
    caja.classList.remove('hidden'); caja.classList.add('flex');
    caja.innerHTML = `<p class="font-body text-body-md ${SUAVE}">Consultando…</p>`;
    try { caja.innerHTML = respuestaPregunta(n, await api(`/api/preguntas/${n}`)); } catch (e) { caja.innerHTML = insignia('critico', e.message); }
  };
  document.querySelectorAll('[data-pregunta]').forEach((b) => { b.onclick = () => pregunta(Number(b.dataset.pregunta)); });
  // Enlace directo #/preguntas/<n> (o «todas»): abre esas respuestas.
  if (abrir === 'todas') await Promise.all(preguntas.map((p) => pregunta(p.numero)));
  else if (abrir) await pregunta(Number(abrir));
}

// ---------------------------------------------------------------------------
// Navegación
// ---------------------------------------------------------------------------

const RUTAS = [
  [/^#?\/?$/, vistaTablero, 'tablero'],
  [/^#\/tablero$/, vistaTablero, 'tablero'],
  [/^#\/tickets$/, vistaTickets, 'tickets'],
  [/^#\/tickets\/([a-z0-9_]+)$/, vistaTicket, 'tickets'],
  [/^#\/cortes$/, vistaCortes, 'cortes'],
  [/^#\/cortes\/([a-z0-9_]+)$/, vistaCorte, 'cortes'],
  [/^#\/explicacion(?:\/([a-z0-9_]+))?(?:\/([a-z0-9_]+))?$/, vistaExplicacion, 'explicacion'],
  [/^#\/preguntas(?:\/([0-9]|todas))?$/, vistaPreguntas, 'preguntas'],
];

function marcaNavegacion(seccion) {
  document.querySelectorAll('#nav-escritorio a').forEach((a) => {
    const on = a.dataset.seccion === seccion;
    a.className = on ? NAV_ACTIVO : NAV_INACTIVO;
    if (on) a.setAttribute('aria-current', 'page'); else a.removeAttribute('aria-current');
  });
  document.querySelectorAll('#nav-movil a').forEach((a) => { a.className = a.dataset.seccion === seccion ? MOVIL_ACTIVO : MOVIL_INACTIVO; });
}

async function navega() {
  const h = location.hash || '#/';
  const ruta = RUTAS.find(([re]) => re.test(h));
  if (!ruta) { location.hash = '#/tablero'; return; }
  const [re, vista, seccion] = ruta;
  marcaNavegacion(seccion);
  window.scrollTo(0, 0);
  try {
    api('/api/estado').then((e) => { document.getElementById('ahora').textContent = `Ahora: ${e.ahora.texto}`; }).catch(() => {});
    await vista(...h.match(re).slice(1));
  } catch (e) { pintaError(e); }
}

document.getElementById('tema').onclick = () => {
  const oscuro = document.documentElement.classList.toggle('dark');
  localStorage.setItem('gemelo-tema', oscuro ? 'oscuro' : 'claro');
};
window.addEventListener('hashchange', navega);
navega();
