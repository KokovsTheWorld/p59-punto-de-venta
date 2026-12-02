# Guion de demostración — gemelo digital #59

Tiempo estimado: unos 12 minutos. Todo se hace desde `gemelo/`. Los resultados que se
muestran aquí son los que da el escenario de `datos_demo.pl`.

## 0. Preparación

```bash
cd gemelo
swipl -g run_tests -t halt tests/reglas_tests.pl     # debe decir: All 81 tests passed
swipl servidor.pl &                                  # http://localhost:8060/
swipl cargar.pl                                      # en otra terminal: consola
```

Abre `http://localhost:8060/` en el navegador (también desde Windows). Cada paso de este
guion tiene su pantalla, indicada como **Interfaz:**; las consultas de consola muestran
que el gemelo funciona igual sin la interfaz. Para leer el JSON en la terminal:
`curl -s localhost:8060/api/estado | python3 -m json.tool`.

## 1. Estado de las dos sucursales

**Interfaz:** `#/tablero`.


`GET /api/estado` y `GET /api/cajas`: 2 sucursales, 4 cajas, 8 turnos y 12 tickets.
9 ventas ocurrieron, 2 están en duda (`t03`, `t12`) y 1 no ocurrió (`t05`). De los
cortes, 4 cuadran, 3 están pendientes y 1 no cuadra. Las alertas vienen ordenadas por
gravedad, y la gravedad la decide Prolog.

## 2. La venta que se quedó a medias

**Interfaz:** `#/tickets/t03` y `#/explicacion/t03/venta`.


```prolog
?- explica(t03, venta).
```

Lo que hay que señalar:

- **Sabido**: el efectivo de $200 recibido; los envíos `e31`, `e32` (con la misma clave
  `k03`) y `e33` (con la clave nueva `k03b`); la afirmación de la clienta.
- **Inferido**: `e31` y `e32` son un solo cobro repetido; `k03b` es un cobro distinto,
  así que hay un posible doble cargo. «Sin respuesta» no es un rechazo, y la
  declaración no prueba nada.
- **No se sabe**: el resultado de `k03` y de `k03b`; lo resolvería la respuesta del
  banco, el comprobante de la terminal con su número de autorización o el reporte de
  cierre.
- **Riesgos**: declararla ocurrida le falla a la tienda; declararla no ocurrida le
  falla a la clienta; cobrar otra vez con otra clave le cobra dos veces.

Contraste: `?- explica(t04, venta).` (un reenvío con la misma clave que se aprobó: un
solo cargo) y `?- explica(t05, venta).` (rechazada: se libera la mercancía).

## 3. Por qué no se puede afirmar ni negar

**Interfaz:** en `#/explicacion/t03/venta`, botones «Probar como hipótesis» de cada clave (aprobado o rechazado).


```prolog
?- suponiendo([+evento(t03, aprobado(e32), 1474)], decide(t03, decision(venta, V, _, _), _)).
V = ocurrida.
?- suponiendo([+evento(t03, rechazado(e32), 1474), +evento(t03, rechazado(e33), 1474)],
              decide(t03, decision(venta, V, _, _), _)).
V = no_ocurrida.
?- decide(t03, decision(venta, V, _, _), _).
V = no_se_sabe.          % los hechos originales no cambiaron
```

## 4. La cancelación de un ticket de ayer

**Interfaz:** `#/tickets/t02` (sección «Cancelación») y `#/explicacion/t10/cancelacion` → «Probar como hipótesis» con la autorización de `jorge`.


```prolog
?- explica(t02, cancelacion).
```

**Procede** con la autorización de `irma` (gerente de Tijuana). Se anota en `tu2_c2` y
el corte de `tu1_c2` (cerrado a las 15:00) no se modifica. Se reversan $123.37 a la
tarjeta y se devuelven **US$10.00** en dólares: al tipo de cambio de hoy, 18.55,
serían $185.50 en vez de $180.00, y la tienda devolvería $5.50 de más. Se aplica el 8 %
original y la mercancía regresa al inventario. Como estaba timbrado, el paso fiscal es
cancelar el CFDI o emitir uno de egreso (por confirmar); la respuesta también dice qué
sería distinto si el timbrado estuviera pendiente.

```prolog
?- decide(tu1_c2, decision(corte, V, _, _), _).    % V = cuadra (sigue igual)
```

## 5. La tasa de IVA con vigencia dudosa

**Interfaz:** `#/tickets/t06` (sección «Impuestos») y `#/explicacion/t06/tasa`.


```prolog
?- explica(t06, tasa).
```

El ticket se abrió el día 1 a las 23:57 (8 % confirmado) y se pagó el día 2 a las
00:01, cuando la prórroga sigue **sin confirmar**. Manda el instante de la venta, así
que la tasa queda dudosa entre 8 y 16. Con 8 %, el total por partida es $247.96 y el
total por total $247.97 (con 16 %: $266.32 contra $266.34); la diferencia sale de los
residuos de cada partida. Si la tasa real es 16 %, la tienda debe $18.36 al fisco; si
se «corrige» a 16 % y la buena era 8 %, el cliente paga $18.36 de más.

```prolog
?- suponiendo([-estimulo(8, 1440, _, sin_confirmar), +estimulo(8, 1440, 527039, 1470)],
              decide(t06, decision(tasa, V, _, _), _)).          % V = cierta
```

## 6. Un descuento rechazado y su explicación

**Interfaz:** `#/tickets/t07` (sección «Descuentos») y `#/preguntas/2`.


```prolog
?- explica(t07, descuentos).
?- responde(2, [], R).                 % ¿por qué el cupón no se aplicó al ticket 7?
```

La promoción de temporada sí se aplica (10 % sobre 2 termos). El cupón no: lo consumió
`t08` en la caja 4, que lo reservó antes y cuya venta ocurrió. La cortesía de 15 % de
`elena` (con tope de 10 %) no se aplica sin autorización, y puede darla `irma`. En `t08`
el cupón gana a la promoción porque da mayor beneficio. La cortesía de 40 % en `t11` se
marca como captura sospechosa: ningún rol puede autorizarla.

## 7. Un corte con una venta en proceso

**Interfaz:** `#/cortes/tu2_c2` (cada desenlace de `t03` evaluado como hipótesis, comparación descartada, conteo que cuadraría) y `#/cortes/tu2_c1`.


```prolog
?- explica(tu2_c2, corte).
?- conteo_que_cuadraria(tu2_c2, mxn, Min, Max).      % 71250..71450
?- explica(tu2_c1, corte).                           % el que no cuadra
```

En `tu2_c2` la respuesta es **no se sabe todavía**. Pesos: el esperado es $513.34 y el
contado $713.50; la diferencia de +$200.16 se explica con +$200.00 de la venta en
proceso `t03` y +$0.16 de redondeo de vuelto, y no queda nada sin explicar. Dólares: se
esperaban US$60.00 y se contaron US$60.00. Convertirlo todo al tipo del cierre daría un
falso +$26.50, y esa comparación se descarta. La cajera puede irse entregando la
custodia al gerente.

En `tu2_c1` la respuesta es **no cuadra**: −$0.08 de redondeo y **−$50.00 sin
explicar**, que quedan a la vista. La comparación ingenua lo «reduciría» a −$43.25.

## 8. Las cinco consultas lógicas

**Interfaz:** `#/preguntas/todas` (las cinco respondidas a la vez) o el botón «Preguntar» de cada una.


```prolog
?- forall(between(1, 5, N), (responde(N, [], R), memberchk(respuesta_texto=T, R), format("~w. ~s~n", [N, T]))).
```

O en la API: `GET /api/preguntas/1` … `GET /api/preguntas/5`, y
`GET /api/hipotesis?ticket=t03&tipo=rechazo`. La pregunta 5 también comprueba que
`hechos_originales_intactos = si`.

Para cerrar: las cinco son consultas sobre **las mismas reglas** (`decide/3`,
`faltante/3`, `suponiendo/2`). En un script, cada una sería una función nueva.
