# Prompt para Google Stitch — Gemelo digital #59 (Prolog)

> **Estado (2026-11-26):** ✅ **diseño generado en Google Stitch por el estudiante**
> con este prompt, exportado en `stitch.zip` /
> `stitch/` (5 pantallas + `gemelo_digital_pos_59_design_system.md`) e **integrado** en
> `../web/` (ver la sección 6). El agente que redactó el prompt no tiene acceso a
> Stitch: la generación la hizo el estudiante.
>
> El diseño de la parte Erlang (`../../design/PROMPT_STITCH.md`) muestra procesos,
> cajas en tiempo real y fallas inyectadas. El gemelo necesita otra cosa: **hacer
> visible una deducción**, es decir, qué se sabe, qué se infiere, qué no se sabe y por
> qué. Por eso tiene su propio diseño.

## 1. Qué hacer (paso a paso)

1. Abre <https://stitch.withgoogle.com> con tu cuenta de Google.
2. Crea un proyecto llamado **`p59-gemelo-prolog`** en modo **Web** (responsivo).
3. Pega el **prompt maestro** (sección 2) y genera.
4. Dentro del mismo proyecto, pega cada **prompt de pantalla** (sección 3) que no
   haya salido o que haya salido mal. Así se conserva el estilo.
5. Verifica que existan las **5 pantallas**, en español y con los estados visuales de
   la sección 2.
6. Exporta el proyecto como ZIP («Export → Download code» de cada pantalla, o el ZIP
   del proyecto). Debe traer, por pantalla, una carpeta con `code.html` y
   `screen.png`, y además el `DESIGN.md`.
7. Coloca el ZIP en **`gemelo/design/stitch.zip`** (o descomprímelo en
   `gemelo/design/stitch/`) y avisa al agente. Él lo inspecciona, adapta el HTML a
   `gemelo/web/` y lo conecta a la API, sin meter reglas en JavaScript.
8. Toma capturas de evidencia (proyecto, prompt y una pantalla) y guárdalas en
   `gemelo/design/evidencias/`.

## 2. Prompt maestro (copiar completo)

```text
Diseña una aplicación web responsiva en ESPAÑOL (México) llamada «Gemelo digital — Punto de venta #59».
Es el panel de AUDITORÍA de una tienda de Tijuana con dos sucursales (una en la franja fronteriza y otra
en el interior), 2 cajas por sucursal, 2 turnos, unos 12 tickets. No es un punto de venta para cobrar:
es la pantalla donde un gerente o auditor ve QUÉ DEDUJO un modelo lógico (escrito en Prolog) sobre cada
venta y cada corte de caja, y POR QUÉ. Cada decisión trae su explicación.

Lo más importante del diseño: distinguir a la vista tres tipos de conocimiento, siempre con color + icono
+ etiqueta de texto (nunca solo color):
  • SABIDO (hecho registrado): gris azulado, icono de documento, etiqueta «Sabido».
  • INFERIDO (deducido por una regla): azul, icono de engrane o flecha, etiqueta «Inferido», y debajo el
    nombre de la regla que lo produjo en texto pequeño.
  • NO SE SABE (falta evidencia): violeta con borde punteado, icono de signo de interrogación, etiqueta
    «No se sabe», y debajo «Lo resolvería: …».
Además: RIESGO («si se decide X, se le falla a: tienda / cliente / cajero») con icono de balanza en ámbar,
y FALTA («para que cambie la decisión falta…, quién puede darlo») con icono de llave.

Estados de las decisiones (badges grandes, color + texto):
  correcto = verde «Ocurrida», «Cuadra», «Procede», «Tasa cierta»
  advertencia = ámbar «No ocurrida», «No procede», «Tasa inferida»
  desconocido = violeta «No se sabe», «Tasa dudosa», «Corte pendiente»
  crítico = rojo «No cuadra», «Historia imposible», «Captura sospechosa»

Estilo: sobrio y técnico, alto contraste, pensado para proyectarse en una exposición y leerse en celular.
Tipografía sans-serif; montos y minutos con números tabulares. Montos como $1,234.56 (MXN) y US$12.00
(USD); tipo de cambio con 4 decimales (18.5500 MXN/USD). Los instantes del modelo se muestran como
«día 2, 00:35» (el modelo usa un reloj propio, no la hora real). Color de acento azul petróleo (#0F4C5C);
fondo gris muy claro; tarjetas blancas. Incluye variante de modo oscuro.

Navegación: barra superior con el nombre, el instante del gemelo («Ahora: día 2, 00:35») y 5 secciones:
Tablero · Tickets · Cortes · Explicación · Preguntas. En celular, menú inferior con iconos.

Toda la información viene de una API; la interfaz no calcula nada: solo muestra textos y montos que ya
llegan redactados. Deja espacios claros para listas de longitud variable.

Pantallas: 1) Tablero general, 2) Detalle de ticket, 3) Detalle de corte, 4) Panel de explicación lógica,
5) Consultas del gemelo (cinco preguntas).
```

## 3. Prompts de pantalla

### 3.1 Tablero general

```text
Pantalla «Tablero». Arriba, una fila de tarjetas de conteo: Sucursales (2), Cajas (4), Turnos (8),
Tickets (12), Ventas ocurridas (9, verde), Ventas en duda (2, violeta), Ventas no ocurridas (1, ámbar),
Cortes pendientes (3, violeta), Cortes que no cuadran (1, rojo).
Debajo, dos columnas (una en celular): a la izquierda, cada sucursal como tarjeta con su zona
(«Franja fronteriza» / «Interior») y sus dos cajas; cada caja muestra su turno actual, el cajero y un
badge del corte («No se sabe», «No cuadra», «Cuadra»), y una lista compacta de sus tickets con el badge
de la venta. A la derecha, «Alertas» ordenadas por gravedad: rojo primero (t11 Captura sospechosa,
t12 Historia imposible, tu2_c1 Corte no cuadra), luego violeta (t03 Cobro dudoso, t06 Tasa dudosa,
tu2_c2 Corte pendiente) y ámbar (t07 Tope excedido, t10 Cancelación pendiente). Cada alerta es un enlace
al detalle.
```

### 3.2 Detalle de ticket

```text
Pantalla «Ticket t03». Encabezado: identificador, sucursal (Tijuana, franja fronteriza), caja c2, turno
tu2_c2, cajero fer, abierto el «día 2, 00:22», y el badge grande de la venta: «NO SE SABE — pendiente de
revisión».
Secciones en tarjetas (acordeón en celular):
 • Partidas: tabla producto, cantidad, precio, descuento, base.
 • Descuentos: aplicados (verde) y descartados (gris tachado) con su razón y «qué falta».
 • Impuestos: tasa (badge «Tasa dudosa: 8 % o 16 %»), instante que decide la tasa, y una mini tabla que
   compara «redondeo por partida» contra «redondeo por total» con la diferencia en centavos.
 • Pagos: por forma y moneda (efectivo $200.00 en custodia; tarjeta $176.38 solicitada).
 • Intentos de cobro: agrupados por CLAVE. Clave k03: envíos e31 (sin respuesta) y e32 (silencio) → «un
   solo cobro repetido». Clave k03b: envío e33 (silencio) → «cobro distinto». Aviso ámbar: «Posible
   doble cargo».
 • Timbrado: estado (timbrado / fallido / pendiente).
 • Línea de tiempo de eventos con su instante («[día 2, 00:24] se envía el cobro e31…»).
 • Decisión del gemelo: veredicto, siguientes pasos numerados (retener mercancía, resguardar efectivo,
   consultar al banco k03 y k03b, no reintentar con clave nueva…).
 • «Qué falta para resolverlo»: tarjetas FALTA con quién puede darlo (banco adquirente).
Botón secundario «Ver explicación completa» que abre el panel de explicación.
```

### 3.3 Detalle del corte

```text
Pantalla «Corte del turno tu2_c2 (caja 2)». Badge grande: «NO SE SABE TODAVÍA — venta en proceso t03».
Dos datos destacados: «¿Se puede cerrar? No» y «¿La cajera puede irse? Sí, entregando la custodia al
gerente».
Dos columnas, una por moneda (PESOS y DÓLARES), nunca sumadas entre sí. En cada una, una tabla tipo
estado de cuenta: Fondo inicial, + Efectivo de ventas, − Vuelto calculado, − Devoluciones, − Retiros,
= Esperado; Contado; Diferencia. Debajo, «La diferencia se explica así» como barra apilada o lista:
venta en proceso +$200.00 (violeta), redondeo de vuelto +$0.16 (gris), sin explicar $0.00 (rojo si no es
cero). Lista de movimientos con ticket.
Caja aparte, en ámbar: «Comparación descartada: convertir todo a pesos al tipo de cambio del cierre
(18.5500) daría una diferencia de $26.50 que no existe».
Sección «Ventas en proceso» con sus dos desenlaces posibles (si ocurre / si no ocurre) y «Conteo que
haría cuadrar el corte: entre $712.50 y $714.50».
Pasos: no cerrar todavía, resolver la venta t03, entregar el efectivo en custodia al gerente.
Variante del mismo componente para un corte que NO CUADRA (rojo, «sin explicar −$50.00», pasos:
recontar con el gerente, no atribuir al cajero sin investigar).
```

### 3.4 Panel de explicación lógica

```text
Pantalla «Explicación». Selector arriba: entidad (ticket o turno) y aspecto (venta, tasa, descuentos,
cancelación, corte). Resumen con contadores por clase: Sabido 10, Inferido 13, No se sabe 2, Reglas 6,
Riesgos 3, Falta 2.
Cuerpo en tres columnas en escritorio (pestañas en celular): «Lo sabido» (hechos y eventos con su
instante), «Lo inferido» (cada inferencia con la regla que la produjo y los hechos que la sostienen,
conectados con una línea fina), «Lo que no se sabe» (cada duda con «Lo resolvería: …»).
Debajo: «Reglas aplicadas» (lista con el texto de cada regla), «A quién se le falla» (tarjetas de
riesgo tienda/cliente/cajero) y «Qué tendría que cambiar» (tarjetas FALTA, cada una con un botón
«Probar como hipótesis»).
Filtro por clase con chips (Sabido, Inferido, No se sabe, Regla, Riesgo, Falta).
```

### 3.5 Consultas del gemelo

```text
Pantalla «Preguntas al gemelo». Cinco tarjetas, cada una con la pregunta, su tipo de consulta como
etiqueta y un botón «Preguntar»:
 1. ¿Se puede cerrar el corte de la caja 2? — Decisión
 2. ¿Por qué el cupón no se aplicó al ticket 7? — Explicación
 3. ¿Qué tickets del turno siguen en duda? — Todas las respuestas
 4. ¿Qué tendría que pasar para que proceda esa cancelación? — La pregunta al revés
 5. ¿Qué pasaría si el cobro dudoso resulta rechazado? — Hipótesis
Cada tarjeta, al responder, muestra: la respuesta en una frase grande, la consulta Prolog usada en un
bloque de código pequeño (p. ej. decide(Tu, decision(corte, V, D, P), X)), y un enlace a la explicación.
La pregunta 5 muestra una tabla «Antes / Después» (venta de t03: No se sabe → No ocurrida; corte tu2_c2:
No se sabe → Cuadra) con un sello verde «Hechos originales intactos».
Un pie de página explica en una línea: «Las cinco preguntas usan las mismas reglas; ninguna tiene una
función propia».
```

## 4. Qué NO debe traer el diseño

- Formularios para cobrar o capturar ventas (eso es la parte Erlang).
- Reglas, umbrales o cálculos en JavaScript: la API entrega todo redactado.
- Dependencias de Internet obligatorias (al integrarlo se quitan el CDN de Tailwind y
  las fuentes remotas, como se hizo en la parte Erlang).

## 5. Contrato de datos (para quien integre)

| Pantalla | Rutas de la API |
|---|---|
| Tablero | `GET /api/estado`, `GET /api/cajas` |
| Detalle de ticket | `GET /api/tickets/<id>`, `/eventos`, `/faltantes` |
| Detalle de corte | `GET /api/turnos/<id>`, `GET /api/turnos/<id>/corte` |
| Explicación | `GET /api/decidir/<id>?aspecto=<a>` |
| Preguntas | `GET /api/preguntas`, `GET /api/preguntas/<n>`, `GET /api/hipotesis?ticket=<t>&tipo=rechazo` |

Cada elemento de explicación llega como `{clase, texto, termino}`; cada decisión como
`{aspecto, veredicto, veredicto_texto, estado_visual, datos, pasos}`; cada monto como
`{moneda, centavos, texto}`. La interfaz usa `texto` y `estado_visual` tal cual.

## 6. Integración (lo que se hizo con la exportación)

- **Tema sin cambios:** la configuración de Tailwind se extrajo tal cual de los
  `code.html` (idéntica en las cinco pantallas) a `../web-src/tailwind.config.js`.
  Solo se añadieron las rutas de contenido, los plugins que el CDN cargaba (`forms`,
  `container-queries`) y un `safelist` con los tamaños de icono.
- **Sin Internet:** se quitaron el CDN de Tailwind y las fuentes remotas. El CSS se
  compila en local (`../scripts/construir_css.sh`), y las fuentes y un subconjunto de
  iconos están en `../web/fonts/`.
- **Una sola página:** las cinco pantallas son vistas de `../web/recursos/app.js`, que
  conserva el marcado y las clases de Stitch (barra superior, navegación inferior en
  celular, tarjetas, insignias de estado, columnas sabido/inferido/no se sabe, tabla
  antes/después).
- **Contenido real:** los datos de ejemplo que inventó Stitch (p. ej. «Sucursal 1 —
  Otay», cajeros «luis»/«sofia», montos y razones que no existen en el escenario) se
  descartaron. Todo lo que se muestra sale de la API del gemelo.
- **Sin lógica:** lo que la maqueta resolvía con texto fijo (p. ej. «si t03 ocurre →
  Cuadra») ahora lo calcula Prolog con hipótesis (`desenlaces_verificados/2`), y el
  botón «Probar como hipótesis» llama a `/api/verificar`.
- **Evidencias:** capturas de la aplicación funcionando en `evidencias/app-*.png`,
  tomadas con Chrome sin interfaz, más una a 390 px de ancho (`app-celular-corte.png`).
