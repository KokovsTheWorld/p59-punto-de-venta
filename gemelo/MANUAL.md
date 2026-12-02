# Manual de usuario — Gemelo digital del punto de venta #59

Este manual es para quien **usa** el gemelo: un gerente, un auditor, quien revisa el
proyecto o quien lo expone. Para los detalles técnicos (arquitectura, API, contrato
lógico, supuestos) consulta [`README.md`](README.md); para la presentación paso a paso,
[`DEMO.md`](DEMO.md).

---

## 1. ¿Qué es el gemelo?

Es un **modelo lógico de la tienda** escrito en Prolog. No cobra ni registra ventas:
eso lo hace la simulación en Erlang. El gemelo **lee lo que pasó** (pagos, envíos a la
terminal, conteos de caja, autorizaciones…) y **deduce**:

- si una venta **ocurrió**, **no ocurrió** o **no se sabe** todavía;
- qué **tasa de IVA** le corresponde y qué tan segura es;
- qué **descuentos** aplican, cuáles no y por qué;
- si una **cancelación** procede, quién debe autorizarla y en qué turno se anota;
- si un **corte de caja** cuadra, no cuadra o todavía no se puede saber.

Cada respuesta viene con **su explicación**: qué hechos se usaron, qué reglas se
aplicaron, qué no se sabe, qué evidencia resolvería la duda y a quién se le falla si
se decide mal.

> **Importante:** los datos son un **escenario de demostración** (2 sucursales,
> 4 cajas, 8 turnos, 12 tickets). Nombres, precios, promociones y tipos de cambio son
> del ejercicio, no de una tienda real. El reloj del gemelo marca **«día 2, 00:35»**:
> es un instante del modelo, no la hora de tu computadora.

---

## 2. Arrancar y abrir el gemelo

### Requisito
SWI-Prolog instalado en Ubuntu (WSL). Si no lo tienes:

```bash
sudo apt update && sudo apt install swi-prolog-nox
```

### Arrancar
En una terminal de Ubuntu:

```bash
cd ~/p59-punto-de-venta/gemelo
swipl servidor.pl
```

Cuando veas `Gemelo digital #59 en http://localhost:8060/`, el gemelo está listo.
**Deja esa terminal abierta** mientras lo usas. Para detenerlo: `Ctrl+C`.

### Abrir
En el navegador de Windows (Chrome o Edge): **http://localhost:8060/**

No necesita Internet: estilos, fuentes e iconos están dentro del proyecto.

### Problemas comunes

| Lo que ves | Qué hacer |
|---|---|
| «No se pudo consultar al gemelo» en la página | El servidor no está corriendo: revisa la terminal y vuelve a ejecutar `swipl servidor.pl`. |
| `Address already in use` en la terminal | El puerto 8060 está ocupado. Usa otro: `swipl servidor.pl 9000` y abre `http://localhost:9000/`. |
| `swipl: command not found` | Falta instalar SWI-Prolog (ver arriba). |
| Cambié `datos_demo.pl` y no veo el cambio | Los hechos se cargan al arrancar: detén el servidor (`Ctrl+C`) y vuelve a arrancarlo. |
| Quiero verlo como en un celular | En Chrome: `F12` y luego `Ctrl+Shift+M` (vista de dispositivo). |

La parte Erlang usa otro puerto (8059), así que puedes tener **las dos aplicaciones
abiertas a la vez**.

---

## 3. Cómo leer lo que muestra

### 3.1 Colores de las decisiones

Ningún estado depende solo del color: siempre lleva **icono y texto**.

| Color | Icono | Significa | Ejemplos |
|---|---|---|---|
| Verde | ✔ círculo | Correcto, confirmado | «Ocurrida», «Cuadra», «Procede», «Tasa cierta» |
| Ámbar | ⚠ triángulo | Advertencia: algo no procede o es débil | «No ocurrida», «No procede», «Tasa inferida» |
| Violeta, borde punteado | ? | **No se sabe**: falta evidencia | «No se sabe», «Tasa dudosa», «No se sabe todavía» |
| Rojo | ! círculo | Crítico: hay que actuar | «No cuadra», «Historia imposible», «Captura sospechosa» |

> El violeta **no es un error**: es el gemelo diciendo honestamente «con lo que hay
> registrado no puedo afirmarlo ni negarlo». Por ejemplo, un cobro con tarjeta sin
> respuesta del banco no es un cobro rechazado.

### 3.2 Tipos de conocimiento en una explicación

| Etiqueta | Aspecto | Qué es |
|---|---|---|
| **Sabido** | Gris azulado, icono de documento | Un hecho registrado: un pago, un envío a la terminal, un conteo. Si tiene instante, se muestra a la derecha («día 2, 00:24»). |
| **Inferido** | Azul, icono de engrane | Una conclusión del gemelo. Debajo dice **qué regla** la produjo y **en qué hechos se sostiene**. |
| **No se sabe** | Violeta, borde punteado | Algo que no se puede determinar y **qué evidencia lo resolvería**. |
| **Regla** | Gris | El texto de la regla aplicada, en español. |
| **Condición** | Insignia «Se cumple / No se cumple / No se sabe» | Cada requisito de una decisión evaluado en tres valores. |
| **Riesgo** | Ámbar, icono de balanza | **A quién se le falla** si se decide mal: la tienda, el cliente o el cajero. |
| **Falta** | Icono de llave | **Qué tendría que pasar** para que cambie la decisión y quién puede darlo. |

### 3.3 Montos, tiempos y tipo de cambio

- Pesos: `$1,234.56`; dólares: `US$12.00`. **Pesos y dólares nunca se suman.**
- Tipo de cambio con 4 decimales: `18.5500 MXN/USD`.
- Instantes del modelo: `día 2, 00:35`.

---

## 4. Recorrido por las pantallas

La barra superior (o la barra inferior en el celular) tiene cinco secciones. El botón
del círculo mitad negro, arriba a la derecha, cambia entre **modo claro y oscuro**; la
elección se recuerda.

### 4.1 Tablero — `#/tablero`

![Tablero](design/evidencias/app-tablero.png)

- **Fila de conteos:** sucursales, cajas, turnos y tickets; ventas ocurridas, en duda
  y no ocurridas; cortes pendientes y que no cuadran. Debajo de cada número aparecen
  los identificadores (`t03 · t12`).
- **Sucursales y cajas:** cada caja muestra su **turno actual**, el cajero, el estado
  de su corte (clic para abrirlo) y sus tickets con el estado de la venta. Si un ticket
  tiene una situación crítica, aparece una segunda insignia roja. Abajo se resume el
  **turno anterior**.
- **Alertas:** ordenadas por gravedad (rojo, violeta, ámbar). Cada una dice qué pasa y
  lleva al ticket o al corte.

### 4.2 Tickets — `#/tickets` y `#/tickets/<id>`

`#/tickets` lista todos los tickets con su venta y sus situaciones. Al abrir uno:

![Detalle del ticket t03](design/evidencias/app-ticket-t03.png)

| Sección | Qué mirar |
|---|---|
| **Encabezado** | Estado de la venta («No se sabe — Pendiente de revisión») y las situaciones detectadas (cobro dudoso, posible doble cargo…). |
| **Partidas** | Producto, cantidad, precio, descuento y **base gravable** de cada partida. |
| **Descuentos** | Verde: aplicados, con quién los autorizó. Tachados: descartados, con **razón**, **qué falta** y **quién puede** darlo. |
| **Impuestos** | Tasa (cierta, inferida o dudosa), **el instante que decide la tasa** y la tabla con los dos métodos de redondeo (por partida y por total) y su diferencia en centavos. |
| **Pagos e intentos de cobro** | Los pagos por forma y moneda, el vuelto y los envíos **agrupados por clave**: «un solo cobro repetido» (misma clave) o «cobro distinto» (clave nueva, en ámbar). Estado del timbrado. |
| **Cancelación** | Si se pidió: si procede, qué autorización requiere, en qué turno se anota, cuánto y cómo se devuelve, tipo de cambio original y de hoy, inventario y paso fiscal. |
| **Decisión del gemelo** | Cada aspecto (venta, tasa, descuentos, cancelación) con su veredicto y **los pasos a seguir**, numerados. |
| **Qué falta para resolverlo** | Las dudas abiertas y qué evidencia o quién las resolvería. Si no aparece, no hay nada pendiente. |
| **Línea de tiempo** | Todos los eventos del ticket con su instante. |

Ejemplo de cancelación (ticket del turno anterior):

![Cancelación del ticket t02](design/evidencias/app-ticket-t02-cancelacion.png)

### 4.3 Cortes — `#/cortes` y `#/cortes/<turno>`

`#/cortes` muestra un cuadro por turno con su estado. Al abrir uno:

![Corte con una venta en proceso](design/evidencias/app-corte-tu2_c2.png)

- **Encabezado:** estado del corte y su motivo; selector rápido de turnos; **¿Se puede
  cerrar?** y **¿El cajero puede irse?**
- **Una columna por moneda:** fondo, más efectivo de ventas, menos vuelto calculado,
  devoluciones y retiros; **esperado**, **contado** y **diferencia**.
  - La fila «Diferencia» es verde si esa moneda concilia, violeta si todavía no se
    sabe (por ejemplo, por una venta en proceso) y roja si no concilia.
- **La diferencia se explica así:** las causas conocidas (venta en proceso, redondeo
  de vuelto, efectivo por devolver, vuelto mal entregado) y lo que queda **sin
  explicar**, que nunca se oculta.
- **Movimientos:** cada entrada y salida con su ticket.
- **Ventas en proceso:** cada desenlace posible del cobro pendiente («si el banco
  aprueba…», «si rechaza…») **evaluado de verdad como hipótesis**, con el estado que
  tendría el corte.
- **Comparación descartada** (ámbar): cuánto «faltaría» o «sobraría» si se
  convirtiera todo a pesos al tipo de cambio del cierre, y por qué esa cifra es falsa.
- **Conteo que haría cuadrar el corte:** el rango de efectivo que el cajero tendría
  que contar.

Un corte que **no cuadra** se ve así (diferencia sin explicar en rojo):

![Corte que no cuadra](design/evidencias/app-corte-tu2_c1.png)

### 4.4 Explicación — `#/explicacion/<entidad>/<aspecto>`

![Panel de explicación](design/evidencias/app-explicacion-t10.png)

1. Arriba elige la **entidad** (un ticket o un turno) y el **aspecto** (venta, tasa,
   descuentos, cancelación o corte).
2. Verás el veredicto, los pasos y un **contador por tipo** de conocimiento.
3. Tres columnas: **Lo sabido**, **Lo inferido** y **Lo que no se sabe**. En el celular
   son tres pestañas.
4. Debajo: **condiciones** evaluadas en tres valores, **reglas aplicadas**, **a quién
   se le falla** y **qué tendría que cambiar**.

#### Probar como hipótesis

En «Qué tendría que cambiar», cada faltante tiene uno o más botones **Probar como
hipótesis**. Al pulsarlo, el gemelo **supone** ese hecho (por ejemplo, «la gerente
autoriza la cancelación» o «el banco rechaza el cobro»), vuelve a decidir y muestra
una tabla **Antes (real) / Después (hipótesis)**.

- La hipótesis **no modifica los datos**: la insignia verde «Hechos originales
  intactos» lo confirma, y al recargar la página todo sigue igual.
- Varias personas pueden probar hipótesis al mismo tiempo sin afectarse entre sí.

### 4.5 Preguntas — `#/preguntas`

![Las cinco preguntas](design/evidencias/app-preguntas.png)

Las cinco preguntas de «Por qué no basta un script». Pulsa **Preguntar** en cada una,
o abre **`#/preguntas/todas`** para verlas todas respondidas (o `#/preguntas/3` para
una sola).

| # | Pregunta | Qué responde |
|---|---|---|
| 1 | ¿Se puede cerrar el corte de la caja 2? | Una decisión, con su motivo y si el cajero puede irse. |
| 2 | ¿Por qué el cupón no se aplicó al ticket 7? | La cadena completa: qué otro ticket lo usó, en qué caja y cuándo. |
| 3 | ¿Qué tickets del turno siguen en duda? | Todos los que cumplen la condición, con lo que falta para cada uno. |
| 4 | ¿Qué tendría que pasar para que proceda esa cancelación? | La pregunta al revés: qué falta, y la verificación como hipótesis. |
| 5 | ¿Qué pasaría si el cobro dudoso resulta rechazado? | Tabla antes/después de la venta, la tasa y el corte. |

Cada respuesta muestra también la **consulta Prolog** que la produjo: las cinco usan
las mismas reglas.

---

## 5. Tareas frecuentes

| Quiero… | Dónde |
|---|---|
| Saber si una venta se cobró | Ticket → encabezado y «Pagos e intentos de cobro». Si dice «No se sabe», mira «Qué falta para resolverlo». |
| Saber qué hacer con una venta dudosa | Ticket → «Decisión del gemelo» → aspecto Venta (retener mercancía, resguardar efectivo, consultar al banco…). |
| Saber por qué no se aplicó un descuento | Ticket → «Descuentos» (razón, qué falta, quién puede autorizarlo) o la pregunta 2. |
| Revisar la tasa de IVA de un ticket | Ticket → «Impuestos». |
| Autorizar o revisar una cancelación | Ticket → «Cancelación»; para ver qué pasaría con la autorización: Explicación → aspecto Cancelación → «Probar como hipótesis». |
| Cerrar un corte | Cortes → turno: «¿Se puede cerrar?». Si dice No, sigue los «Pasos». |
| Saber cuánto efectivo debería haber | Cortes → turno: fila «= Esperado» de cada moneda. |
| Ver todo lo que está mal o pendiente | Tablero → «Alertas». |
| Explicarle a alguien una decisión | Explicación → elige entidad y aspecto. |

---

## 6. Usar el gemelo sin la interfaz (consola de Prolog)

```bash
cd ~/p59-punto-de-venta/gemelo
swipl cargar.pl
```

```prolog
?- explica(t03).                          % todas las decisiones de t03, redactadas
?- explica(tu2_c2, corte).                % solo el corte de un turno
?- decide(t03, D, X).                     % la decisión como término; «;» da la siguiente
?- situacion(T, cobro_dudoso, _).         % ¿qué tickets tienen un cobro dudoso?
?- situacion(t03, S, _).                  % ¿qué situaciones tiene t03?
?- responde(1, [], R).                    % las cinco preguntas: responde(1..5, [], R)
?- suponiendo([+autorizacion(jorge, cancelacion(t10), 1475)],
              explica(t10, cancelacion)). % hipótesis, sin cambiar los datos
?- halt.                                  % salir
```

---

## 7. Preguntas frecuentes

**¿Por qué un corte dice «No se sabe todavía» si la diferencia está explicada?**
Porque hay una venta en proceso. Su efectivo está en la gaveta, pero no se sabe si es
una venta o dinero que hay que devolver, ni cuánto cobró el banco. El gemelo no cierra
un corte con una venta sin desenlace; aun así te dice si el cajero puede irse.

**¿Por qué «sin respuesta» no es «rechazado»?**
Porque la terminal pudo perder la respuesta y el banco haber cobrado. Si el gemelo lo
tomara por rechazo, se podría cobrar dos veces a la clienta.

**¿Por qué la tasa de un ticket es «dudosa»?**
Porque la venta ocurrió en un periodo en que la vigencia del estímulo fronterizo no
está confirmada en los datos. El gemelo muestra el total con 8 % y con 16 % y quién
perdería con cada error. (En el escenario esa duda es intencional; el estudiante
verificó por separado que el decreto real sigue vigente.)

**¿Qué es «Historia imposible»?**
Que los eventos registrados se contradicen (por ejemplo, un cobro aprobado antes de
enviarse, o aprobado y rechazado a la vez). El gemelo no decide sobre ellos como si
fueran ciertos: pide revisar la bitácora.

**¿Puedo registrar ventas, cobrar o corregir datos desde la página?**
No. La interfaz es de **solo lectura**. Los datos se cambian en `datos_demo.pl` (y se
reinicia el servidor). Para «qué pasaría si…» usa las hipótesis.

**¿Una hipótesis cambia los datos?**
No. Se evalúa aparte, solo para esa consulta, y se descarta al terminar.

**¿De dónde salen los umbrales (2 minutos de silencio, tope de cortesía de 10 %, etc.)?**
Son supuestos del ejercicio, confirmados por el estudiante, centralizados en
`configuracion.pl`. Se pueden consultar en `http://localhost:8060/api/supuestos`.

---

## 8. Glosario

| Término | Significado |
|---|---|
| **Ticket** | Comprobante de una venta (`t01`…`t12`). |
| **Turno** | Periodo de una caja con un cajero (`tu1_c1` = turno 1 de la caja 1). |
| **Clave de envío** | Identificador que lleva un cobro por la red. Misma clave = mismo cobro (aunque se reenvíe); clave nueva = cobro distinto. |
| **Venta en proceso** | Venta sin desenlace todavía (cobro sin respuesta, por ejemplo). |
| **Efectivo en custodia** | Efectivo recibido de una venta en duda: está en la gaveta pero aún no es venta. |
| **Corte** | Conciliación del efectivo contado contra el esperado, por moneda. |
| **Esperado** | Lo que debería haber en la gaveta; el gemelo lo deduce, nadie lo captura. |
| **Sin explicar** | Parte de la diferencia del corte que ninguna causa conocida justifica. |
| **Estímulo fronterizo** | Tasa de IVA de 8 % en la región fronteriza, sujeta a vigencia. |
| **Redondeo por partida / por total** | Dos formas de redondear el IVA que pueden diferir en centavos. |
| **Cortesía** | Descuento manual que captura una persona; tiene tope según su rol. |
| **Hipótesis** | Suposición temporal para ver qué decidiría el gemelo, sin cambiar los datos. |
