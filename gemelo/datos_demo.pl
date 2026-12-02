/*  datos_demo.pl — Escenario de demostración del gemelo (escala reducida).

    TODO lo que hay aquí es del EJERCICIO salvo las tasas de IVA (16 % y 8 %,
    del problema original). Sucursal del interior, cajas, turnos, personas,
    productos, precios, tipos de cambio, promociones, cupones y topes son
    supuestos para que las cinco situaciones se puedan reproducir. No son datos
    de una tienda real.

    Unidades:
      tiempo   minutos desde un origen fijo: minuto 0 = día 1, 00:00.
               El día 1 es el último día de un periodo de vigencia del
               estímulo fronterizo; la medianoche es el minuto 1440.
               Minutos negativos = antes del día 1.
      dinero   centavos enteros (MXN o USD según el hecho). Nada de flotantes.
      tc       tipo de cambio MXN por USD en diezmilésimos (18.4000 = 184000).
      precios  antes de IVA.

    Ningún hecho guarda una conclusión: no hay «venta ocurrida», «tasa de la
    partida», «efectivo esperado» ni «turno de la devolución». Eso lo deducen
    las reglas.
*/
:- module(datos_demo, []).

:- discontiguous
       ticket/3, partida/4, pago/4, evento/3, vuelto/3, total_registrado/2,
       reserva_cupon/4, cortesia_capturada/5, autorizacion/3,
       solicitud_cancelacion/4, reembolso/4, declaracion/4, conteo/4,
       rol/2, adscripcion/2.

% ---------------------------------------------------------------------------
% Instante del gemelo: día 2, 00:35. Las reglas nunca leen el reloj.
ahora(1475).

% ---------------------------------------------------------------------------
% Sucursales y cajas
sucursal(s_tijuana,  frontera).
sucursal(s_interior, interior).

nombre(s_tijuana,  'Sucursal Tijuana (franja fronteriza)').
nombre(s_interior, 'Sucursal interior (ficticia, del ejercicio)').

caja(c1, s_tijuana).
caja(c2, s_tijuana).
caja(c3, s_interior).
caja(c4, s_interior).

% ---------------------------------------------------------------------------
% Personas
rol(ana,   cajero).   adscripcion(ana,   s_tijuana).
rol(beto,  cajero).   adscripcion(beto,  s_tijuana).
rol(elena, cajero).   adscripcion(elena, s_tijuana).
rol(fer,   cajero).   adscripcion(fer,   s_tijuana).
rol(carla, cajero).   adscripcion(carla, s_interior).
rol(dario, cajero).   adscripcion(dario, s_interior).
rol(gaby,  cajero).   adscripcion(gaby,  s_interior).
rol(hugo,  cajero).   adscripcion(hugo,  s_interior).
rol(irma,  gerente).  adscripcion(irma,  s_tijuana).
rol(jorge, gerente).  adscripcion(jorge, s_interior).

% ---------------------------------------------------------------------------
% Turnos: turno(Turno, Caja, Cajero, Apertura, Cierre). Cierre = abierto.
% Turno 1: día 1, 07:00–15:00 (cerrado). Turno 2: desde las 15:00 (abierto).
turno(tu1_c1, c1, ana,   420, 900).
turno(tu1_c2, c2, beto,  420, 900).
turno(tu1_c3, c3, carla, 420, 900).
turno(tu1_c4, c4, dario, 420, 900).
turno(tu2_c1, c1, elena, 900, abierto).
turno(tu2_c2, c2, fer,   900, abierto).
turno(tu2_c3, c3, gaby,  900, abierto).
turno(tu2_c4, c4, hugo,  900, abierto).

% ---------------------------------------------------------------------------
% Productos (nombre) e inventario inicial por sucursal
producto(p01, 'Pilas AA (4 piezas)').
producto(p02, 'Cable USB-C 1 m').
producto(p03, 'Termo de acero 500 ml').
producto(p04, 'Cuaderno profesional').
producto(p05, 'Detergente líquido 1 L').
producto(p06, 'Foco LED 9 W').
producto(p07, 'Audífonos alámbricos').
producto(p08, 'Paraguas').
producto(p09, 'Cinta adhesiva').
producto(p10, 'Bolígrafos (10 piezas)').

inventario_inicial(S, P, 10) :-
    member(S, [s_tijuana, s_interior]),
    producto(P, _).

% ---------------------------------------------------------------------------
% Tipo de cambio USD registrado con su instante (simulado).
tipo_cambio(usd, 180000,  400).   % 18.0000 desde el día 1, 06:40
tipo_cambio(usd, 182500, 1000).   % 18.2500 desde el día 1, 16:40
tipo_cambio(usd, 184000, 1300).   % 18.4000 desde el día 1, 21:40
tipo_cambio(usd, 185500, 1460).   % 18.5500 desde el día 2, 00:20

% ---------------------------------------------------------------------------
% Estímulo fronterizo: estimulo(Tasa, Desde, Hasta, Confirmado).
% Confirmado = minuto de la última confirmación, o sin_confirmar.
% Periodo vigente hasta el fin del día 1, confirmado hace 3 días.
estimulo(8, -525600, 1439, -4320).
% Prórroga anunciada para el periodo siguiente, SIN confirmar.
estimulo(8, 1440, 527039, sin_confirmar).

% ---------------------------------------------------------------------------
% Promociones, cupones y cortesías (inventados para el ejercicio)
promocion(temporada_termo, p03,   promocion).
promocion(cupon_c15,       p03,   cupon).
promocion(cortesia,        todos, cortesia).

condicion(temporada_termo, cantidad_minima(2)).
condicion(temporada_termo, vigente(900, 10979)).
condicion(cupon_c15,       vigente(0, 10979)).
condicion(cupon_c15,       uso_unico).

beneficio(temporada_termo, porcentaje(10)).
beneficio(cupon_c15,       porcentaje(15)).

% Descuentos del mismo grupo no se acumulan sobre la misma partida.
excluyente(temporada_termo, precio).
excluyente(cupon_c15,       precio).

% ===========================================================================
% TURNO 1 (cerrado)
% ===========================================================================

% t01 — caja 1, venta normal en efectivo (frontera, antes de la medianoche).
ticket(t01, tu1_c1, k01).
partida(t01, p05, 2, 6290).
partida(t01, p09, 1, 2150).
pago(t01, efectivo, mxn, 20000).
vuelto(t01, mxn, 4100).
total_registrado(t01, 15908).
evento(t01, abierto,            480).
evento(t01, efectivo_recibido,  483).
evento(t01, timbrado,           490).

% t02 — caja 2, pagado en dólares y tarjeta. Hoy se cancela (situación 2).
ticket(t02, tu1_c2, k02).
partida(t02, p08, 1, 23500).
partida(t02, p04, 1, 4590).
pago(t02, efectivo, usd, 1000).
pago(t02, tarjeta,  mxn, 12337).
total_registrado(t02, 30337).
evento(t02, abierto,                         600).
evento(t02, efectivo_recibido,               603).
evento(t02, cobro_enviado(e21, k02, 12337),  604).
evento(t02, aprobado(e21),                   605).
evento(t02, timbrado,                        620).
% Hoy: el cliente regresa a la caja 2; la gerente autoriza; se ejecuta.
solicitud_cancelacion(t02, c2, fer, 1450).
autorizacion(irma, cancelacion(t02), 1452).
evento(t02, cancelado, 1455).
reembolso(t02, tarjeta,  mxn, 12337).
reembolso(t02, efectivo, usd, 1000).

% t10 — caja 3 (interior), efectivo; el timbrado falló. Hoy piden
% cancelarlo y nadie lo ha autorizado (pregunta 4).
ticket(t10, tu1_c3, k10).
partida(t10, p02, 1, 14950).
partida(t10, p06, 2, 3990).
pago(t10, efectivo, mxn, 30000).
vuelto(t10, mxn, 3400).
total_registrado(t10, 26599).
evento(t10, abierto,            700).
evento(t10, efectivo_recibido,  703).
evento(t10, timbrado_fallido,   710).
solicitud_cancelacion(t10, c3, gaby, 1465).

% ===========================================================================
% TURNO 2 (abierto)
% ===========================================================================

% --- Caja 1 (frontera) -----------------------------------------------------

% t04 — tarjeta: la terminal no responde y la red reenvía con la MISMA clave;
% el reenvío se aprueba. Un solo cobro.
ticket(t04, tu2_c1, k04).
partida(t04, p07, 1, 19900).
pago(t04, tarjeta, mxn, 21492).
total_registrado(t04, 21492).
evento(t04, abierto,                         1200).
evento(t04, cobro_enviado(e41, k04, 21492),  1202).
evento(t04, sin_respuesta(e41),              1204).
evento(t04, cobro_enviado(e42, k04, 21492),  1205).
evento(t04, aprobado(e42),                   1206).
evento(t04, timbrado,                        1210).

% t07 — promoción, cupón ya usado en otra caja y cortesía sin autorización
% (situación 4, pregunta 2). Pagado en dólares con vuelto en pesos.
ticket(t07, tu2_c1, k07).
partida(t07, p03, 2, 28900).
partida(t07, p08, 1, 23500).
reserva_cupon(cupon_c15, t07, 2, 1382).
cortesia_capturada(t07, p08, 15, elena, 1383).
pago(t07, efectivo, usd, 4500).
vuelto(t07, mxn, 1250).
total_registrado(t07, 81562).
evento(t07, abierto,            1380).
evento(t07, efectivo_recibido,  1386).
evento(t07, timbrado,           1390).

% t06 — se abre antes de la medianoche y se paga después (situación 3).
ticket(t06, tu2_c1, k06).
partida(t06, p01, 1, 8990).
partida(t06, p04, 1, 4590).
partida(t06, p06, 1, 3990).
partida(t06, p10, 1, 5390).
pago(t06, efectivo, mxn, 25000).
vuelto(t06, mxn, 200).
total_registrado(t06, 24796).
evento(t06, abierto,            1437).
evento(t06, efectivo_recibido,  1441).

% --- Caja 2 (frontera) -----------------------------------------------------

% t09 — cortesía de 20 % autorizada por la gerente; dólares con vuelto.
ticket(t09, tu2_c2, k09).
partida(t09, p07, 1, 19900).
cortesia_capturada(t09, p07, 20, fer, 1002).
autorizacion(irma, descuento(t09, p07), 1003).
pago(t09, efectivo, usd, 1000).
vuelto(t09, mxn, 1050).
total_registrado(t09, 17194).
evento(t09, abierto,            1000).
evento(t09, efectivo_recibido,  1005).
evento(t09, timbrado,           1010).

% t11 — dólares y pesos con vuelto, a otro tipo de cambio; una cortesía de
% 40 % que nadie puede autorizar.
ticket(t11, tu2_c2, k11).
partida(t11, p02, 1, 14950).
partida(t11, p09, 2, 2150).
cortesia_capturada(t11, p02, 40, fer, 1351).
pago(t11, efectivo, usd, 1000).
pago(t11, efectivo, mxn, 3000).
vuelto(t11, mxn, 600).
total_registrado(t11, 20790).
evento(t11, abierto,            1350).
evento(t11, efectivo_recibido,  1352).
evento(t11, timbrado,           1355).

% t03 — LA VENTA QUE SE QUEDÓ A MEDIAS (situación 1). Pago mixto: efectivo
% recibido; la tarjeta no responde; la red reenvía con la misma clave y el
% cajero reintenta con una clave nueva. La clienta dice que ya le cargaron.
ticket(t03, tu2_c2, k03).
partida(t03, p02, 1, 14950).
partida(t03, p07, 1, 19900).
pago(t03, efectivo, mxn, 20000).
pago(t03, tarjeta,  mxn, 17638).
total_registrado(t03, 37638).
evento(t03, abierto,                          1462).
evento(t03, efectivo_recibido,                1463).
evento(t03, cobro_enviado(e31, k03, 17638),   1464).
evento(t03, sin_respuesta(e31),               1466).
evento(t03, cobro_enviado(e32, k03, 17638),   1466).
evento(t03, cobro_enviado(e33, k03b, 17638),  1468).
declaracion(t03, clienta, cargo_en_su_banco, 1469).

% --- Caja 3 (interior) -----------------------------------------------------

% t05 — tarjeta rechazada.
ticket(t05, tu2_c3, k05).
partida(t05, p10, 1, 5390).
pago(t05, tarjeta, mxn, 6252).
total_registrado(t05, 6252).
evento(t05, abierto,                         1100).
evento(t05, cobro_enviado(e51, k05, 6252),   1102).
evento(t05, rechazado(e51),                  1103).

% --- Caja 4 (interior) -----------------------------------------------------

% t08 — promoción y cupón sobre la misma partida; reservó el cupón primero.
ticket(t08, tu2_c4, k08).
partida(t08, p03, 2, 28900).
reserva_cupon(cupon_c15, t08, 1, 1382).
pago(t08, tarjeta, mxn, 56991).
total_registrado(t08, 56991).
evento(t08, abierto,                          1381).
evento(t08, cobro_enviado(e81, k08, 56991),   1384).
evento(t08, aprobado(e81),                    1385).
evento(t08, timbrado,                         1388).

% t12 — historia imposible: aprobación antes del envío, y el mismo envío
% aprobado y rechazado.
ticket(t12, tu2_c4, k12).
partida(t12, p09, 1, 2150).
pago(t12, tarjeta, mxn, 2494).
total_registrado(t12, 2494).
evento(t12, abierto,                          1400).
evento(t12, timbrado,                         1401).
evento(t12, aprobado(e121),                   1402).
evento(t12, cobro_enviado(e121, k12, 2494),   1403).
evento(t12, rechazado(e121),                  1404).

% ===========================================================================
% Conteos de caja: conteo(Turno, Tipo, Moneda, Monto). Tipo: fondo | retiro | contado
% ===========================================================================
conteo(tu1_c1, fondo,   mxn, 100000).  conteo(tu1_c1, fondo,   usd, 0).
conteo(tu1_c1, contado, mxn, 115900).  conteo(tu1_c1, contado, usd, 0).
conteo(tu1_c2, fondo,   mxn, 100000).  conteo(tu1_c2, fondo,   usd, 2000).
conteo(tu1_c2, contado, mxn, 100000).  conteo(tu1_c2, contado, usd, 3000).
conteo(tu1_c3, fondo,   mxn, 100000).  conteo(tu1_c3, fondo,   usd, 0).
conteo(tu1_c3, contado, mxn, 126600).  conteo(tu1_c3, contado, usd, 0).
conteo(tu1_c4, fondo,   mxn, 100000).  conteo(tu1_c4, fondo,   usd, 0).
conteo(tu1_c4, contado, mxn, 100000).  conteo(tu1_c4, contado, usd, 0).

% Caja 1: la cajera ya contó; falta dinero que nada explica.
conteo(tu2_c1, fondo,   mxn, 100000).  conteo(tu2_c1, fondo,   usd, 0).
conteo(tu2_c1, contado, mxn, 118550).  conteo(tu2_c1, contado, usd, 4500).
% Caja 2: la cajera ya contó; hay un retiro y una venta en proceso.
conteo(tu2_c2, fondo,   mxn, 100000).  conteo(tu2_c2, fondo,   usd, 5000).
conteo(tu2_c2, retiro,  mxn, 50000).
conteo(tu2_c2, contado, mxn, 71350).   conteo(tu2_c2, contado, usd, 6000).
% Cajas 3 y 4: todavía no cuentan.
conteo(tu2_c3, fondo,   mxn, 100000).  conteo(tu2_c3, fondo,   usd, 0).
conteo(tu2_c4, fondo,   mxn, 100000).  conteo(tu2_c4, fondo,   usd, 0).
