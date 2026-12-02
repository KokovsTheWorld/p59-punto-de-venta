# #59 — Punto de venta: gemelo digital en SWI-Prolog

Extensión del proyecto #59 ([`PROBLEMA.md`](PROBLEMA.md), contexto para agentes en
[`CONTEXTO_AGENTES.md`](CONTEXTO_AGENTES.md)). El problema original está en
[`../problema/readme.md`](../problema/readme.md) y no se modificó; tampoco el código
Erlang.

> **¿Solo quieres usarlo?** Lee el manual de usuario: [`MANUAL.md`](MANUAL.md).
> Guion de demostración: [`DEMO.md`](DEMO.md).

## 1. Objetivo

El gemelo es el **modelo lógico** de la tienda: hechos que reflejan su estado y reglas
que reflejan cómo se decide en ella. Para cada ticket y cada turno, el gemelo responde
**una decisión y su explicación**: ¿la venta ocurrió?, ¿qué tasa lleva?, ¿qué descuento
aplica y quién lo autoriza?, ¿procede la cancelación y en qué corte se anota?, ¿cuánto
efectivo debe haber y el corte cuadra? Cuando no hay evidencia suficiente, la respuesta
es **«no se sabe»**, junto con qué evidencia lo resolvería y a quién se le falla si se
decide mal.

## 2. Erlang y Prolog: cada cosa en su lugar

En **Erlang/OTP** se resolvió la *operación*: cuatro cajas que cobran al mismo tiempo,
un `gen_statem` por venta, un proceso de inventario que serializa reservas, supervisores
que reinician lo que cae y fallas inyectadas (terminal que no responde, reintentos de
red, procesos muertos). Esa parte contesta «¿qué está pasando en las cajas?» y garantiza
que nada se pierda cuando algo falla. En **Prolog** se resolvió el *juicio* sobre lo que
pasó: con los hechos que produce la operación (envíos con su clave, respuestas o su
ausencia, pagos, conteos), el gemelo **deduce** si la venta ocurrió, qué es elegible,
qué es válido y qué todavía no se puede saber, y deja la cadena de razones a la vista de
quien audita. Un proceso Erlang sabe su estado; no puede contestar «¿por qué el cupón no
se aplicó?», «¿qué tendría que pasar para que proceda esta cancelación?» o «¿qué pasaría
si este cobro se rechaza?». Prolog contesta las tres con las mismas reglas, porque
consultar al revés, enumerar todas las respuestas y suponer hechos es lo que hace un
motor lógico.

## 3. Arquitectura

```text
  datos_demo.pl ──► hechos.pl ──► reglas.pl (+ reglas/*.pl) ──► consultas.pl ──► servidor.pl ──► web/
  (escenario)       hecho/1 y      decide/3, situacion/3,       5 preguntas,      library(http)   solo
                    suponiendo/2   faltante/3, 3 valores        hipótesis,        JSON en /api    muestra
  configuracion.pl ─────────────►  (supuestos y umbrales)       vistas            ▲
                                                 explicaciones.pl (texto y JSON) ─┘
```

- **Todo el estado son hechos** (`datos_demo.pl`). Ningún hecho guarda una conclusión.
- **Las reglas solo leen hechos con `hecho/1`.** Por eso una hipótesis
  (`suponiendo/2`) añade o retira hechos en predicados `thread_local` sin tocar el
  escenario. Cada hilo del servidor ve solo sus propios supuestos, y al terminar la
  consulta se deshacen, aunque falle o lance un error.
- **Las explicaciones se generan en Prolog** (`explicaciones.pl`), incluido el texto
  en español, el formato de montos y minutos y el estado visual de cada veredicto.
- **El servidor** (`servidor.pl`) solo traduce HTTP a consultas.
- **La interfaz** (`web/`) se diseñó en Google Stitch y solo consulta la API y pinta lo
  que llega: textos redactados en Prolog, montos ya formateados y `estado_visual`. No
  tiene umbrales, sumas ni reglas (ver §6, «Interfaz»).

Bibliotecas usadas, todas estándar de SWI-Prolog: `plunit`, `lists`, `apply`,
`aggregate`, `pairs`, `occurs`, `error`, `clpfd` (el invariante del corte) y
`http/*`. No se usa Python. La interfaz no depende de Internet: el CSS se compiló con
Tailwind en local y las fuentes (Instrument Sans, Red Hat Text, Source Code Pro y un
subconjunto de Material Symbols, todas con licencia OFL/Apache) están en `web/fonts/`.

## 4. Requisitos e instalación (Ubuntu 26.04 en WSL)

```bash
sudo apt update
sudo apt install swi-prolog-nox     # 9.2.9 en el repositorio universe de Ubuntu 26.04
swipl --version
```

Se probó con **SWI-Prolog 9.2.9** (el mismo paquete de Ubuntu 26.04).
`swi-prolog-nox` trae todo lo necesario, incluida `library(http)`. El paquete
`swi-prolog` (con interfaz gráfica) también sirve.

## 5. Estructura

```text
gemelo/
├── PROBLEMA.md, CONTEXTO_AGENTES.md   enunciado de la extensión (no se modificaron)
├── configuracion.pl     supuestos y umbrales, centralizados (§9)
├── datos_demo.pl        escenario: 2 sucursales, 4 cajas, 8 turnos, 12 tickets, 10 productos
├── hechos.pl            vocabulario, hecho/1, suponiendo/2 (hipótesis), hechos_base/1
├── reglas.pl            decide/3, situacion/3, faltante/3; incluye:
│   └── reglas/
│       ├── comunes.pl       lógica de tres valores, estructura, tipo de cambio
│       ├── venta.pl         S1: cobros, claves, ocurrencia
│       ├── pagos.pl         valor de los pagos, vuelto, efectivo en gaveta
│       ├── descuentos.pl    S4: promociones, cupones, cortesías, topes
│       ├── impuestos.pl     S3: tasa por zona e instante, redondeos
│       ├── cancelacion.pl   S2: autorización, turno contable, reembolso
│       ├── corte.pl         S5: invariante del corte (clpfd), causas
│       └── historia.pl      historias imposibles
├── explicaciones.pl     catálogo de reglas, texto en español, JSON
├── consultas.pl         las 5 preguntas, hipótesis, vistas para la API, explica/1
├── cargar.pl            carga todo en la consola
├── servidor.pl          servidor HTTP y API JSON
├── tests/reglas_tests.pl   pruebas plunit
├── web/
│   ├── index.html           esqueleto de la interfaz (diseño de Stitch)
│   ├── recursos/app.js      vistas: solo consulta la API y pinta (sin reglas)
│   ├── recursos/gemelo.css  CSS compilado (se versiona; no hace falta recompilar)
│   └── fonts/               fuentes locales
├── web-src/                 configuración de Tailwind exportada de Stitch + hoja de entrada
├── scripts/construir_css.sh recompila el CSS (solo al cambiar la interfaz)
├── design/
│   ├── PROMPT_STITCH.md     prompt usado en Google Stitch
│   ├── stitch.zip, stitch/  exportación de Stitch (5 pantallas + sistema de diseño)
│   └── evidencias/          capturas de la aplicación real
├── MANUAL.md            manual de usuario
└── DEMO.md              guion de demostración
```

## 6. Uso

Todo se ejecuta desde `gemelo/`.

```bash
swipl -g run_tests -t halt tests/reglas_tests.pl   # pruebas
swipl servidor.pl                                  # http://localhost:8060/
swipl servidor.pl 9000                             # otro puerto
swipl cargar.pl                                    # consola con el gemelo cargado
```

El puerto por omisión es **8060**, para no chocar con la parte Erlang (8059).

### Interfaz

Abre `http://localhost:8060/` (desde Windows también funciona, porque WSL reenvía
`localhost`). Tiene las cinco pantallas del diseño de Stitch, se adapta al celular y
tiene modo oscuro (botón de contraste):

| Pantalla | Dirección | Qué muestra |
|---|---|---|
| Tablero | `#/tablero` | conteos, sucursales → cajas → turno actual con su corte y tickets, alertas por gravedad |
| Tickets | `#/tickets`, `#/tickets/t03` | partidas con base gravable, descuentos aplicados y descartados, tasa y los dos redondeos, pagos e intentos por clave, timbrado, cancelación, decisión, qué falta y línea de tiempo |
| Cortes | `#/cortes`, `#/cortes/tu2_c2` | conciliación por moneda, causas de la diferencia, lo sin explicar, comparación descartada, cada desenlace de la venta en proceso evaluado como hipótesis y el rango de conteo que cuadraría |
| Explicación | `#/explicacion/t03/venta` | lo sabido, lo inferido (con su regla y sus apoyos), lo que no se sabe, condiciones en tres valores, reglas, riesgos y «Probar como hipótesis» |
| Preguntas | `#/preguntas`, `#/preguntas/5`, `#/preguntas/todas` | las cinco preguntas con su respuesta, la consulta Prolog usada y la tabla antes/después |

Para recompilar el CSS después de cambiar la interfaz: `scripts/construir_css.sh`
(descarga Tailwind 3.4.17 la primera vez; con `TAILWIND=/ruta/al/binario` usa uno
existente). `scripts/construir_css.sh --iconos` además regenera el subconjunto de
iconos. Ninguno de los dos hace falta para usar el gemelo.

### Consultas de ejemplo (consola)

```prolog
?- decide(t03, D, X).                         % venta a medias: no_se_sabe; ; da tasa
?- explica(t03, venta).                       % lo mismo, redactado
?- situacion(T, cobro_dudoso, Ev).            % ¿qué tickets? -> t03, t12
?- situacion(t03, S, _).                      % ¿qué le pasa a t03?
?- decide(t02, decision(cancelacion, V, D, P), X).   % cancelación de ayer: procede
?- decide(t06, decision(tasa, V, D, _), _).   % cruza la medianoche: dudosa
?- decide(t07, decision(descuentos, V, D, P), _).    % cupón usado y cortesía sin autorización
?- decide(tu2_c2, decision(corte, V, D, P), _).      % corte con venta en proceso: no_se_sabe
?- conteo_que_cuadraria(tu2_c1, mxn, Min, Max).      % el invariante al revés (clpfd)
?- faltante(t10, cancelacion, F).             % qué falta para que proceda
?- suponiendo([+autorizacion(jorge, cancelacion(t10), 1475)],
              decide(t10, decision(cancelacion, V, _, _), _)).   % -> procede
?- hipotesis(rechazo, t03, C), que_pasaria_si(C, [t03, tu2_c2], R).
?- responde(1, [], R).   % … responde(5, [], R): las cinco preguntas
```

### API

| Ruta | Qué devuelve |
|---|---|
| `GET /api/estado` | instante del gemelo, conteos (ventas ocurridas, dudosas, no ocurridas; cortes) y alertas por gravedad |
| `GET /api/cajas` | sucursales → cajas → turnos con su veredicto de corte |
| `GET /api/tickets` | resumen de cada ticket con su veredicto y situaciones |
| `GET /api/tickets/<id>` | ficha: partidas, pagos, vuelto, intentos de cobro por clave, timbrado, eventos, decisiones con explicación, situaciones, faltantes |
| `GET /api/tickets/<id>/eventos` | historial de eventos con su instante y su texto |
| `GET /api/tickets/<id>/faltantes` | qué falta o qué no se sabe, por aspecto |
| `GET /api/tickets/<id>/decision` | todas las decisiones del ticket |
| `GET /api/decidir/<id>[?aspecto=a]` | decisiones de un ticket o un turno, con explicación |
| `GET /api/turnos`, `GET /api/turnos/<id>` | turnos; ficha del turno con sus tickets |
| `GET /api/turnos/<id>/corte` | decisión del corte + rango de conteo que lo haría cuadrar |
| `GET /api/situaciones[?situacion=s][&entidad=e]` | situaciones en ambas direcciones + catálogo |
| `GET /api/preguntas`, `GET /api/preguntas/<1..5>[?ticket=&turno=&caja=&promocion=]` | las cinco preguntas |
| `GET /api/hipotesis?ticket=t03&tipo=rechazo` (o `tipo=aprobacion&clave=k03`) | antes y después, sin tocar los hechos |
| `GET /api/verificar?entidad=t10&aspecto=cancelacion&falta=0&alternativa=0` | prueba como hipótesis la alternativa de un `falta/3` de la explicación («Probar como hipótesis»); la alternativa sale de las reglas, la petición solo elige su número |
| `GET /api/supuestos`, `GET /api/reglas`, `GET /api/vocabulario` | supuestos, texto de las reglas, vocabulario de hechos |

Formato: cada decisión es `{aspecto, veredicto, veredicto_texto, estado_visual, datos,
pasos}`. Cada elemento de explicación es `{clase, texto, termino}`, con clase `sabido |
inferido | desconocido | regla | condicion | falta | riesgo`. Cada monto es
`{moneda, centavos, texto}`. Los errores son JSON `{error, mensaje, codigo}`: 404 si la
entidad o la ruta no existen, 400 si un parámetro es inválido (los identificadores
se validan como `[a-z0-9_]`).

## 7. Contrato lógico

- `decide(+Entidad, -Decision, -Explicacion)`, con
  `Decision = decision(Aspecto, Veredicto, Datos, Pasos)`. Para un ticket los aspectos
  son `venta`, `tasa` y, si aplican, `descuentos` y `cancelacion`; para un turno,
  `corte`. **Al pedir más soluciones, decide/3 entrega los demás aspectos**, uno por
  solución y sin duplicados (está probado).
- `situacion(?Entidad, ?Situacion, -Evidencia)`: funciona en ambas direcciones y cada
  par aparece una sola vez. Situaciones: `cobro_dudoso`, `reintento_duplicado`,
  `posible_doble_cargo`, `doble_cargo`, `venta_ocurrida`, `venta_no_ocurrida`,
  `tasa_dudosa`, `tasa_inferida`, `descuento_no_elegible`, `tope_excedido`,
  `captura_sospechosa`, `cancelacion_pendiente`, `total_inconsistente`,
  `historia_imposible`, `corte_pendiente` y `corte_no_cuadra`.
- **Tres valores** (`si | no | no_se_sabe`, conjunción y disyunción de Kleene en
  `reglas/comunes.pl`). La ausencia de un hecho nunca se convierte en «no» cuando el
  dominio pide tres valores: un envío sin respuesta no es un rechazo, una vigencia sin
  confirmar no es ni 8 % ni 16 %, y una venta en proceso no hace que el corte «no
  cuadre».

### Cómo leer una explicación

| Elemento | Significa |
|---|---|
| `sabido(H)` | hecho registrado (incluye eventos con su instante) |
| `regla(Id)` | regla aplicada; su texto está en `explicaciones.pl` y en `/api/reglas` |
| `inferido(A, Regla, Apoyos)` | deducción, la regla que la produjo y los hechos que la sostienen |
| `condicion(Id, V, Detalle)` | condición evaluada en tres valores |
| `desconocido(Que, Evidencias)` | lo que no se sabe y qué lo resolvería |
| `falta(Que, Quien, Alternativas)` | qué tendría que pasar para cambiar la decisión; cada alternativa es una lista de cambios que se puede probar con `suponiendo/2` |
| `riesgo(SiSeDecide, Perjudicado, Como)` | a quién se le falla con una decisión equivocada |

Hay que distinguir cuatro casos: un **hecho inexistente** (no hay respuesta: «no se
sabe»), un **hecho falso** (rechazado: «no»), un **hecho contradictorio** (aprobado y
rechazado a la vez: `historia_imposible`, y la venta queda en «no se sabe») y una
**situación que todavía no puede resolverse** (corte con una venta en proceso).

## 8. Las cinco situaciones y el escenario

Escenario (todo inventado para el ejercicio salvo las tasas): `ahora(1475)` = día 2,
00:35. El turno 1 (07:00–15:00 del día 1) está cerrado y el turno 2 (desde las 15:00)
está abierto. El día 1 es el último de un periodo de vigencia del estímulo confirmado;
la prórroga para el día 2 está **sin confirmar**.

| Situación | Casos | Lo que deduce el gemelo |
|---|---|---|
| **1. Venta a medias** | `t03` (efectivo + tarjeta; `e31` sin respuesta, `e32` reenvío con la misma clave, `e33` reintento del cajero con otra clave; la clienta dice que ya le cargaron). Contraste: `t04` (reenvío con la misma clave, aprobado), `t05` (rechazada) | `t03` → **no se sabe**: retener la mercancía, el efectivo en custodia, consultar al banco las dos claves, posible doble cargo, qué evidencia lo resuelve y a quién se le falla |
| **2. Cancelación de ayer** | `t02` (USD + tarjeta, turno cerrado; cancelado hoy con autorización de `irma`); `t10` (timbrado fallido, sin autorización) | `t02` **procede**: se anota en `tu2_c2`, el corte de `tu1_c2` no cambia, reverso de $123.37 a la tarjeta y **US$10.00** en dólares (no a la tasa de hoy), 8 % original, inventario de vuelta, paso fiscal según el timbrado. `t10` **no procede**: falta `jorge` |
| **3. Tasa** | `t06` (frontera, abierto 23:57 y pagado 00:01); `t10`/`t11` (misma partida en interior y frontera) | `t06` **dudosa (8 o 16)**: manda el instante de la venta; con 16 % la tienda debería $18.36; por partida $247.96 contra por total $247.97 (con 16 %: $266.32 contra $266.34), y la diferencia se atribuye a los residuos |
| **4. Descuentos** | `t07` (promoción, cupón que ya usó `t08` en otra caja, cortesía 15 % de una cajera con tope 10 %); `t08` (promoción contra cupón); `t09` (cortesía 20 % autorizada); `t11` (cortesía 40 %) | promoción aplicada; cupón descartado («ya lo consumió `t08`»); cortesía sin autorización y quién puede darla (`irma`); en `t08` gana el cupón por beneficio; `t11` es una captura sospechosa |
| **5. Corte** | `tu2_c2` (USD con vuelto en pesos a dos tipos de cambio, devolución de `t02`, retiro de $500, venta `t03` en proceso); `tu2_c1` (faltante) | `tu2_c2` **no se sabe todavía**: +$200.00 de la venta en proceso, +$0.16 de redondeo y $0.00 sin explicar; convertirlo todo al tipo del cierre daría un falso +$26.50. `tu2_c1` **no cuadra**: −$0.08 de redondeo y **−$50.00 sin explicar** |

Las cinco preguntas («Por qué no basta un script») se resuelven en `consultas.pl` con
`decide/3`, `faltante/3` y `suponiendo/2`, sin un predicado de dominio por pregunta.

| # | Respuesta del gemelo (verificada) |
|---|---|
| 1 | Corte de la caja 2: **no se puede cerrar** (no se sabe, por la venta en proceso `t03`); la cajera puede irse entregando la custodia |
| 2 | El cupón no se aplicó a `t07` porque es de un solo uso y lo consumió `t08` (caja 4), que lo reservó antes y cuya venta ocurrió |
| 3 | Siguen en duda: `t03` (caja 2) y `t12` (caja 4, historia imposible) |
| 4 | `t10` no procede; falta la autorización de `jorge`; con ella (como hipótesis) **procede** |
| 5 | Si se rechaza `t03`: la venta no ocurrió, se devuelven $200.00 y el corte de `tu2_c2` **cuadra**; los hechos originales quedan intactos |

## 9. Supuestos del ejercicio (centralizados en `configuracion.pl`)

**Ninguno de estos valores viene de los documentos**: son decisiones del ejercicio. El
estudiante **las confirmó el 2026-11-26** (en el código: origen `ejercicio_confirmado`
y `confirmacion_supuestos/2`). También se pueden consultar en `GET /api/supuestos`.

| Supuesto | Valor | Por qué hace falta | Estado |
|---|---|---|---|
| Silencio de la terminal para tratar un cobro como dudoso | 2 min | distinguir «en espera» de «sin desenlace» | confirmado |
| Cuándo ocurre una venta | todas las formas de pago liquidadas; instante = el último evento | la ocurrencia no es un campo del ticket | confirmado |
| Antigüedad máxima de la confirmación del estímulo | 30 días antes de la venta | distinguir tasa cierta de tasa inferida | confirmado |
| Plazo para cancelar | 7 días desde la venta | condición de la cancelación | confirmado |
| Vigencia de una autorización | 30 min | ¿hay una autorización vigente? | confirmado |
| Tope de cortesía por rol | cajero 10 %, gerente 30 % | situación 4 | confirmado |
| Desempate entre descuentos incompatibles | mayor beneficio para el cliente; luego cupón antes que promoción | resultado único | confirmado |
| Orden de aplicación | promoción/cupón → cortesía → IVA | el orden cambia el total | confirmado |
| Redondeo oficial | por partida, mitad hacia arriba (como en la parte Erlang) | ¿qué total se imprime? | confirmado |
| Redondeo de vuelto aceptado por ticket | hasta 49 centavos | redondeo o vuelto mal entregado | confirmado |
| Diferencia de corte «pequeña» | $1.00 MXN; US$0.00 | ¿cuadra o no? | confirmado |
| Autoridad para cancelar | cajero en su propio turno abierto; si no, un gerente de la sucursal | situación 2 | confirmado |
| Moneda de la devolución | misma forma y moneda; dólares sin vuelto en dólares; si no, pesos al tipo de cambio original | situación 2 | confirmado |
| Vuelto | siempre en pesos; dólares valorados a piso | situación 5 | confirmado |
| Tipos de cambio | 18.0000 / 18.2500 / 18.4000 / 18.5500 (simulados) | datos del escenario | del escenario |
| Productos, precios, promociones, cupón, personas, sucursal interior | inventados | escala reducida | del escenario |
| Todos los productos gravan a la tasa general o a la fronteriza | sin tasa 0 ni exentos | simplificación (es una extensión posible) | confirmado |
| Pasos fiscales de la cancelación | se marcan `por_confirmar` | el gemelo no fija reglas del SAT | confirmado (el paso fiscal exacto sigue `por_confirmar` con contabilidad) |

## 10. Datos verificados y pendientes

- **IVA 16 %, CFDI 4.0, escala de 4 cajas / 600 tickets / 800 productos**: vienen del
  problema original.
- **Estímulo fronterizo de 8 %: verificado por el estudiante en el DOF el 2026-11-26;
  sigue vigente.** El agente no consultó fuentes externas. Referencia exacta del
  decreto (fecha de publicación en el DOF): *pendiente de anotar aquí*.
  Esta verificación **no cambia el escenario**: los minutos del gemelo son ficticios, y
  la prórroga del «día 2» sigue registrada como `sin_confirmar` a propósito, porque esa
  duda es justo lo que la situación 3 debe razonar. Si se quisiera modelar la
  vigencia real, bastaría con confirmar ese hecho (ver la hipótesis
  `al_confirmar_la_vigencia_la_tasa_es_cierta` en las pruebas).
- **Diseño en Google Stitch: hecho por el estudiante** con `design/PROMPT_STITCH.md`.
  La exportación está en `design/stitch.zip` y `design/stitch/`. La integración en
  `web/` conserva el tema (colores, tipografías, espaciado y componentes) sin cambios;
  los datos de ejemplo que inventó Stitch (nombres de sucursal, cajeros, montos) se
  descartaron y todo el contenido sale de la API. Las capturas de la aplicación
  funcionando están en `design/evidencias/`.

## 11. Decisiones de diseño

- **¿Por qué tres valores?** Porque en una tienda lo peligroso es confundir «no sé» con
  «no». Si un cobro sin respuesta se toma por rechazo, se le cobra dos veces a la
  clienta. Si una tasa sin confirmar se toma por cierta, la tienda o el cliente pagan la
  diferencia. Si una venta en proceso se toma por descuadre, se señala sin motivo a la
  cajera. Kleene fuerte da exactamente esto: `si ∧ no_se_sabe = no_se_sabe`,
  `no ∧ no_se_sabe = no`.
- **¿Cuándo ocurre una venta?** Cuando todas sus formas de pago están liquidadas: el
  efectivo registrado y un cobro **lógico** aprobado por cada parte con tarjeta. Un
  cobro lógico es el conjunto de envíos con la misma clave (idempotencia), así que dos
  claves distintas son dos cobros que podrían cargarse ambos. Es una conclusión de
  varios hechos (`venta_ocurrida/3`), no un campo.
- **Trazabilidad de una cancelación.** La venta original sigue «ocurrida» (estado
  `cancelada`); la cancelación es un movimiento nuevo cuyo turno se **deduce**: el
  turno abierto de la caja donde se ejecuta. El corte cerrado se recalcula y es
  idéntico con o sin la cancelación (está probado).
- **Tasa de IVA.** La determinan la zona (sabida), el instante de ocurrencia (inferido)
  y la vigencia del estímulo junto con la fecha de su confirmación. El resultado puede
  ser cierta, inferida, dudosa o no aplica. En la duda, el gemelo calcula el desglose
  con cada tasa candidata y dice cuánto pierde la tienda o el cliente.
- **Cupón de un solo uso.** El servidor central ordena las reservas (`reserva_cupon/4`
  con secuencia, como el proceso de inventario en Erlang). Una reserva posterior solo
  obtiene el cupón si ninguna anterior lo consumió, es decir, lo aplicó y su venta
  ocurrió. Si la anterior sigue en duda, la respuesta es «no se sabe».
- **Efectivo esperado.** No se guarda: lo deduce `invariante_corte/6` (clpfd), por
  moneda, con cada movimiento en dólares valorado a su propio tipo de cambio. La misma
  relación, usada al revés, da el rango de conteo que haría cuadrar el corte. La
  diferencia se parte en venta en proceso, efectivo por devolver, redondeo de vuelto,
  vuelto mal entregado y lo que queda sin explicar, que siempre queda a la vista.
- **Sin lógica en la interfaz.** La API entrega textos, montos formateados y
  `estado_visual` ya resueltos en Prolog; la interfaz solo los pinta.
- **Total impreso.** `total_registrado/2` es lo que imprimió la caja (la simulación).
  El gemelo no lo usa como verdad: lo audita (`total_inconsistente`) y lo usa como lo
  *cobrado* para el vuelto y el reembolso.

## 12. Limitaciones conocidas

- La exportación de Stitch no trajo `screen.png` ni la carpeta `components/` que
  menciona su `DESIGN.md`; no hicieron falta porque los componentes están dentro de cada
  pantalla.
- No hay conexión en vivo con la simulación Erlang: el escenario se carga como hechos.
  Alimentar el gemelo con la bitácora de la parte Erlang es el paso natural siguiente.
- Una hipótesis que adelanta o atrasa `ahora` no retira por sí sola los eventos
  posteriores: hay que retirarlos en la misma hipótesis.
- No se modelan tasa 0 ni exentos, devoluciones parciales, merma, comisiones de la
  terminal ni cambio de cajero a media jornada (extensiones de `PROBLEMA.md`).
- Los pasos fiscales son indicativos y están marcados `por_confirmar`.
- El inventario solo se reporta en la cancelación (qué regresa); no se deduce la
  existencia por sucursal.
