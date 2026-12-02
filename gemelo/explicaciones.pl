/*  explicaciones.pl — De la explicación lógica al texto y al JSON.

    Todo texto que ve una persona se genera aquí, en Prolog. La interfaz
    recibe para cada elemento de la explicación su clase (sabido, inferido,
    desconocido, regla, condicion, falta, riesgo) y su texto ya redactado.
    También aquí se traduce cada veredicto a un estado visual (correcto,
    advertencia, desconocido, critico): JavaScript solo pinta.
*/
:- module(explicaciones,
          [ regla_texto/2,          % ?Id, ?Texto
            clase_item/2,           % +Item, -Clase
            texto_item/2,           % +Item, -String
            item_json/2,            % +Item, -Dict
            explicacion_json/2,     % +Explicacion, -ListaDeDicts
            decision_json/2,        % +Decision, -Dict
            termino_json/2,         % +Termino, -JSON
            humano/2,               % +Termino, -String
            dinero_texto/3,         % +Moneda, +Centavos, -String
            minuto_texto/2,         % +Minuto, -String
            estado_visual/3,        % +Aspecto, +Veredicto, -Estado
            gravedad_situacion/2,   % ?Situacion, ?Gravedad
            etiqueta_veredicto/3,   % +Aspecto, +Veredicto, -Etiqueta
            etiqueta_situacion/2,   % +Situacion, -Etiqueta
            capitaliza/2            % +Texto, -Texto
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(pairs)).
:- use_module(hechos).
:- use_module(configuracion).

:- discontiguous humano/2, termino_json/2.

% ---------------------------------------------------------------------------
% Catálogo de reglas (texto en español de cada regla que el gemelo aplica)
% ---------------------------------------------------------------------------

regla_texto(ocurrencia,
    'Una venta ocurre cuando todas sus formas de pago están liquidadas: el efectivo registrado como recibido y cada parte con tarjeta con un cobro aprobado. El instante es el último de esos eventos.').
regla_texto(sin_respuesta_no_es_rechazo,
    'Un envío sin respuesta (o en silencio más allá del umbral) no es un rechazo: no se sabe si el banco cobró.').
regla_texto(misma_clave_mismo_cobro,
    'Dos envíos con la misma clave son un mismo cobro lógico repetido: el banco cobra a lo más una vez por clave.').
regla_texto(claves_distintas_cobros_distintos,
    'Dos envíos con claves distintas son cobros distintos: no se asumen iguales y podrían cobrarse los dos.').
regla_texto(dicho_no_es_evidencia,
    'Lo que afirma una persona queda registrado, pero no prueba una aprobación.').
regla_texto(efectivo_no_se_pierde,
    'El efectivo recibido no se pierde ni se da por vendido: mientras la venta esté en duda queda en custodia; si no ocurre, se devuelve.').
regla_texto(historia_coherente,
    'Una respuesta no puede llegar antes de su envío, un envío no puede ser aprobado y rechazado, y no se timbra ni se cancela lo que no ocurrió.').
regla_texto(lo_ocurrido_no_se_borra,
    'Una venta ocurrida nunca se borra: se contrarresta con un movimiento nuevo que la referencia.').
regla_texto(autoridad_cancelacion,
    'El cajero de un turno abierto puede cancelar un ticket de su propio turno; un ticket de otro turno o de un turno cerrado requiere a un gerente de la sucursal (supuesto del ejercicio).').
regla_texto(turno_contable,
    'Un movimiento se anota en el turno abierto de la caja donde se ejecuta, en el instante en que se ejecuta; el corte de un turno cerrado no cambia.').
regla_texto(moneda_devolucion,
    'Se devuelve por la misma forma de pago; el efectivo sin vuelto, en la misma moneda y monto en que se recibió, o en pesos al tipo de cambio del ticket original. El tipo de cambio de hoy no se usa.').
regla_texto(inventario_devoluciones,
    'La mercancía de una venta cancelada regresa al inventario (sin merma, supuesto del ejercicio).').
regla_texto(fiscal_por_confirmar,
    'Los pasos fiscales de una cancelación dependen de si el CFDI se timbró; las reglas exactas del SAT se confirman con contabilidad.').
regla_texto(tasa_por_instante,
    'La tasa depende de la zona de la sucursal y del instante en que la venta ocurre, no del instante en que se abre el ticket.').
regla_texto(vigencia_del_estimulo,
    'En la frontera aplica la tasa del estímulo solo si un periodo confirmado cubre el instante de la venta y la confirmación es reciente; si es vieja la tasa es inferida; sin confirmación, no se sabe.').
regla_texto(redondeo_por_partida_y_por_total,
    'Redondear el IVA de cada partida y sumar puede diferir en centavos de sumar y redondear una sola vez: cada partida deja un residuo y los residuos se acumulan.').
regla_texto(elegibilidad_de_descuentos,
    'Un descuento aplica si cumple todas sus condiciones (cantidad mínima, vigencia, producto requerido, disponibilidad del cupón).').
regla_texto(desempate_de_descuentos,
    'Entre descuentos incompatibles sobre la misma partida gana el de mayor beneficio para el cliente; si empatan, el de menor prioridad declarada (cupón antes que promoción).').
regla_texto(tope_por_rol,
    'Una cortesía no puede superar el tope del rol de quien la captura salvo autorización vigente de un gerente de la sucursal con tope suficiente; si supera todo tope, nadie puede autorizarla.').
regla_texto(orden_descuentos,
    'Primero la promoción o el cupón, después la cortesía sobre lo que queda, y al final el IVA sobre la base resultante.').
regla_texto(cupon_un_solo_uso,
    'Un cupón de un solo uso lo consume la reserva con menor secuencia cuya venta ocurre; si esa venta sigue en duda, no se sabe si el cupón está libre.').
regla_texto(invariante_corte,
    'Esperado = fondo + efectivo de ventas ocurridas − vuelto calculado − reembolsos − retiros, por moneda. Contado − esperado se parte en causas conocidas y lo que queda sin explicar.').
regla_texto(esperado_por_moneda,
    'Pesos y dólares se concilian por separado. Convertir todo a una moneda al tipo de cambio del cierre revalúa los dólares y crea una diferencia falsa.').
regla_texto(venta_en_proceso_no_es_descuadre,
    'Una venta en proceso vuelve la respuesta «no se sabe todavía», no «no cuadra»: su efectivo es una causa conocida de la diferencia.').
regla_texto(efectivo_en_custodia,
    'El efectivo de una venta en duda está en la gaveta pero no es venta.').
regla_texto(redondeo_de_vuelto,
    'La diferencia entre el vuelto calculado y el entregado se explica como redondeo hasta el máximo aceptado por ticket; más que eso es un vuelto mal entregado.').

% ---------------------------------------------------------------------------
% Clase y estado visual
% ---------------------------------------------------------------------------

clase_item(sabido(_), sabido).
clase_item(inferido(_, _, _), inferido).
clase_item(desconocido(_, _), desconocido).
clase_item(regla(_), regla).
clase_item(condicion(_, _, _), condicion).
clase_item(falta(_, _, _), falta).
clase_item(riesgo(_, _, _), riesgo).
clase_item(nota(_), nota).

%!  estado_visual(+Aspecto, +Veredicto, -Estado)
%   Estado: correcto | advertencia | desconocido | critico
estado_visual(venta, ocurrida, correcto).
estado_visual(venta, no_ocurrida, advertencia).
estado_visual(venta, no_se_sabe, desconocido).
estado_visual(tasa, cierta, correcto).
estado_visual(tasa, inferida, advertencia).
estado_visual(tasa, dudosa, desconocido).
estado_visual(tasa, no_aplica, correcto).
estado_visual(descuentos, determinados, correcto).
estado_visual(descuentos, no_se_sabe, desconocido).
estado_visual(cancelacion, procede, correcto).
estado_visual(cancelacion, no_procede, advertencia).
estado_visual(cancelacion, no_se_sabe, desconocido).
estado_visual(corte, cuadra, correcto).
estado_visual(corte, no_cuadra, critico).
estado_visual(corte, no_se_sabe, desconocido).

%!  etiqueta_veredicto(+Aspecto, +Veredicto, -Etiqueta)
etiqueta_veredicto(venta, ocurrida, "Ocurrida").
etiqueta_veredicto(venta, no_ocurrida, "No ocurrida").
etiqueta_veredicto(venta, no_se_sabe, "No se sabe").
etiqueta_veredicto(tasa, cierta, "Tasa cierta").
etiqueta_veredicto(tasa, inferida, "Tasa inferida").
etiqueta_veredicto(tasa, dudosa, "Tasa dudosa").
etiqueta_veredicto(tasa, no_aplica, "Sin tasa: no hubo venta").
etiqueta_veredicto(descuentos, determinados, "Descuentos determinados").
etiqueta_veredicto(descuentos, no_se_sabe, "Descuentos: no se sabe").
etiqueta_veredicto(cancelacion, procede, "Procede").
etiqueta_veredicto(cancelacion, no_procede, "No procede").
etiqueta_veredicto(cancelacion, no_se_sabe, "No se sabe").
etiqueta_veredicto(corte, cuadra, "Cuadra").
etiqueta_veredicto(corte, no_cuadra, "No cuadra").
etiqueta_veredicto(corte, no_se_sabe, "No se sabe todavía").

%!  etiqueta_situacion(+Situacion, -Etiqueta)
etiqueta_situacion(S, E) :- humano(S, H), capitaliza(H, E).

capitaliza(T, C) :-
    string_chars(T, [P|R]), !,
    upcase_atom(P, PU), atom_chars(PU, [PC]),
    string_chars(C, [PC|R]).
capitaliza(T, T).

%!  gravedad_situacion(?Situacion, ?Gravedad)
gravedad_situacion(historia_imposible, critico).
gravedad_situacion(doble_cargo, critico).
gravedad_situacion(corte_no_cuadra, critico).
gravedad_situacion(captura_sospechosa, critico).
gravedad_situacion(total_inconsistente, critico).
gravedad_situacion(cobro_dudoso, desconocido).
gravedad_situacion(posible_doble_cargo, advertencia).
gravedad_situacion(tasa_dudosa, desconocido).
gravedad_situacion(corte_pendiente, desconocido).
gravedad_situacion(tope_excedido, advertencia).
gravedad_situacion(cancelacion_pendiente, advertencia).
gravedad_situacion(descuento_no_elegible, advertencia).
gravedad_situacion(tasa_inferida, advertencia).
gravedad_situacion(venta_no_ocurrida, advertencia).
gravedad_situacion(reintento_duplicado, correcto).
gravedad_situacion(venta_ocurrida, correcto).

% ---------------------------------------------------------------------------
% Formato de valores
% ---------------------------------------------------------------------------

dinero_texto(Moneda, C, S) :-
    ( C < 0 -> Signo = "-", A is -C ; Signo = "", A = C ),
    Ent is A // 100, Cent is A mod 100,
    miles(Ent, EntS),
    ( Moneda == usd -> Pref = "US$" ; Pref = "$" ),
    format(string(S), "~w~w~w.~|~`0t~d~2+", [Signo, Pref, EntS, Cent]).

miles(N, S) :-
    number_codes(N, Cs),
    reverse(Cs, R),
    agrupa(R, G),
    reverse(G, Out),
    string_codes(S, Out).

agrupa([A, B, C, D|T], [A, B, C, 0',|R]) :- !, agrupa([D|T], R).
agrupa(L, L).

minuto_texto(M, S) :-
    integer(M), !,
    D is M div 1440 + 1,
    R is M mod 1440,
    H is R // 60, Mi is R mod 60,
    format(string(S), "día ~d, ~|~`0t~d~2+:~|~`0t~d~2+", [D, H, Mi]).
minuto_texto(M, S) :-
    format(string(S), "~w", [M]).

tc_texto(V, S) :-
    E is V // 10000, F is V mod 10000,
    format(string(S), "~d.~|~`0t~d~4+", [E, F]).

%!  humano(+Termino, -String)
%   Traducción genérica y legible de cualquier término.
humano(V, S) :- var(V), !, S = "?".
humano(dinero(Mo, C), S) :- integer(C), !, dinero_texto(Mo, C, S).
humano(minuto(M), S) :- !, minuto_texto(M, S).
humano(tc(V), S) :- integer(V), !, tc_texto(V, S0), format(string(S), "~w MXN/USD", [S0]).
humano(duracion(M), S) :- integer(M), !,
    D is M // 1440, H is (M mod 1440) // 60, Mi is M mod 60,
    (   D > 0 -> format(string(S), "~d d ~d h ~d min", [D, H, Mi])
    ;   H > 0 -> format(string(S), "~d h ~d min", [H, Mi])
    ;   format(string(S), "~d min", [Mi]) ).
humano(+H, S) :- !, texto_hecho(H, T), format(string(S), "suponer: ~w", [T]).
humano(-H, S) :- !, texto_hecho(H, T), format(string(S), "retirar: ~w", [T]).
humano(cond(C, V, D), S) :- !,
    humano(C, CS), valor_texto(V, VS), humano(D, DS),
    format(string(S), "condición «~w» ~w (~w)", [CS, VS, DS]).
humano(K=V, S) :- !, humano(K, KS), humano(V, VS), format(string(S), "~w: ~w", [KS, VS]).
humano(A-B, S) :- !, humano(A, AS), humano(B, BS), format(string(S), "~w (~w)", [AS, BS]).
humano([], "ninguno") :- !.
humano(L, S) :- is_list(L), !,
    maplist(humano, L, Ss),
    atomic_list_concat(Ss, ', ', A), atom_string(A, S).
humano(si, "sí") :- !.
humano(no_se_sabe, "no se sabe") :- !.
humano(A, S) :- atom(A), !,
    (   hecho(producto(A, Nombre)) -> format(string(S), "~w (~w)", [Nombre, A])
    ;   atomic_list_concat(Ps, '_', A),
        maplist(acentua, Ps, Ps2),
        atomic_list_concat(Ps2, ' ', B), atom_string(B, S)
    ).

%   Los identificadores van sin acentos; el texto para personas, con ellos.
acentua(P, Q) :- ( acento(P, Q) -> true ; Q = P ).

acento(aprobacion, 'aprobación').     acento(autorizacion, 'autorización').
acento(cancelacion, 'cancelación').   acento(devolucion, 'devolución').
acento(mercancia, 'mercancía').       acento(numero, 'número').
acento(revision, 'revisión').         acento(podria, 'podría').
acento(pagaria, 'pagaría').           acento(devolveria, 'devolvería').
acento(transito, 'tránsito').         acento(ningun, 'ningún').
acento(minimo, 'mínimo').             acento(maximo, 'máximo').
acento(credito, 'crédito').           acento(promocion, 'promoción').
acento(cupon, 'cupón').               acento(cortesia, 'cortesía').
acento(bitacora, 'bitácora').         acento(senalar, 'señalar').
acento(senalado, 'señalado').         acento(dolares, 'dólares').
acento(publicacion, 'publicación').   acento(confirmacion, 'confirmación').
acento(despues, 'después').           acento(aun, 'aún').
acento(dias, 'días').                 acento(limite, 'límite').
acento(comparacion, 'comparación').   acento(conclusion, 'conclusión').
acento(region, 'región').             acento(ocurrio, 'ocurrió').
acento(pequeno, 'pequeño').
acento(todavia, 'todavía').           acento(estimulo, 'estímulo').
acento(decision, 'decisión').         acento(explicacion, 'explicación').
acento(reves, 'revés').               acento(hipotesis, 'hipótesis').
acento(segun, 'según').              acento(validas, 'válidas').
acento(valida, 'válida').             acento(invalida, 'inválida').
acento(razon, 'razón').               acento(solucion, 'solución').


humano(N, S) :- number(N), !, format(string(S), "~w", [N]).
humano(S0, S) :- string(S0), !, S = S0.
humano(T, S) :- compound(T), !,
    T =.. [F|Args],
    humano(F, FS),
    maplist(humano, Args, ASs),
    atomic_list_concat(ASs, ', ', AA),
    format(string(S), "~w (~w)", [FS, AA]).
humano(T, S) :- format(string(S), "~p", [T]).

% ---------------------------------------------------------------------------
% Texto de cada elemento de la explicación
% ---------------------------------------------------------------------------

texto_item(sabido(H), S) :- !, texto_hecho(H, S).
texto_item(regla(Id), S) :- !,
    ( regla_texto(Id, T) -> true ; configuracion:supuesto_regla(Id, _, T) -> true ; humano(Id, T) ),
    humano(Id, IdS),
    format(string(S), "Regla «~w»: ~w", [IdS, T]).
texto_item(inferido(A, R, _), S) :- !,
    texto_afirmacion(A, AS),
    humano(R, RS),
    format(string(S), "~w (por la regla «~w»)", [AS, RS]).
texto_item(desconocido(Q, Evs), S) :- !,
    humano(Q, QS), humano(Evs, ES),
    format(string(S), "No se sabe: ~w. Lo resolvería: ~w.", [QS, ES]).
texto_item(condicion(Id, V, Det), S) :- !,
    humano(Id, IS), valor_texto(V, VS), humano(Det, DS),
    format(string(S), "Condición «~w»: ~w (~w).", [IS, VS, DS]).
texto_item(falta(Q, Quien, Alts), S) :- !,
    humano(Q, QS), humano(Quien, WS), length(Alts, N),
    format(string(S), "Para que cambie la decisión falta: ~w. Quién puede darlo: ~w. (~d alternativa(s) verificable(s) como hipótesis)", [QS, WS, N]).
texto_item(riesgo(Si, Quien, Como), S) :- !,
    humano(Si, SS), humano(Quien, QS), humano(Como, CS),
    format(string(S), "Si se decide «~w», se le falla a: ~w — ~w.", [SS, QS, CS]).
texto_item(nota(N), S) :- !, humano(N, S).
texto_item(X, S) :- humano(X, S).

valor_texto(si, "se cumple").
valor_texto(no, "no se cumple").
valor_texto(no_se_sabe, "no se sabe").

%!  texto_hecho(+Hecho, -String)
texto_hecho(evento(T, Suceso, M), S) :- !,
    minuto_texto(M, MS), texto_suceso(Suceso, SS),
    format(string(S), "[~w] ~w: ~w.", [MS, T, SS]).
texto_hecho(ticket(T, Tu, K), S) :- !,
    format(string(S), "El ticket ~w es del turno ~w; su envío por la red lleva la clave ~w.", [T, Tu, K]).
texto_hecho(pago(T, tarjeta, Mo, X), S) :- !,
    dinero_texto(Mo, X, D),
    format(string(S), "~w: parte con tarjeta por ~w (capturarla no prueba el cargo).", [T, D]).
texto_hecho(pago(T, efectivo, Mo, X), S) :- !,
    dinero_texto(Mo, X, D),
    format(string(S), "~w: parte en efectivo por ~w.", [T, D]).
texto_hecho(partida(T, P, Q, Pr), S) :- !,
    humano(P, PS), dinero_texto(mxn, Pr, D),
    format(string(S), "~w: ~d × ~w a ~w c/u antes de IVA.", [T, Q, PS, D]).
texto_hecho(declaracion(T, Q, A, M), S) :- !,
    minuto_texto(M, MS), humano(A, AS),
    format(string(S), "[~w] ~w: ~w afirma «~w» (dicho registrado, no evidencia).", [MS, T, Q, AS]).
texto_hecho(solicitud_cancelacion(T, C, P, M), S) :- !,
    minuto_texto(M, MS),
    format(string(S), "[~w] ~w pide cancelar ~w en la caja ~w.", [MS, P, T, C]).
texto_hecho(autorizacion(G, O, M), S) :- !,
    minuto_texto(M, MS), humano(O, OS),
    format(string(S), "[~w] ~w autoriza: ~w.", [MS, G, OS]).
texto_hecho(reembolso(T, F, Mo, X), S) :- !,
    dinero_texto(Mo, X, D),
    format(string(S), "~w: se reembolsó ~w por ~w.", [T, D, F]).
texto_hecho(turno(Tu, C, P, A, Ci), S) :- !,
    minuto_texto(A, AS),
    ( Ci == abierto -> CS = "sigue abierto" ; minuto_texto(Ci, C0), format(string(CS), "cerró el ~w", [C0]) ),
    format(string(S), "Turno ~w: caja ~w, cajero ~w, abrió el ~w y ~w.", [Tu, C, P, AS, CS]).
texto_hecho(conteo(Tu, Tipo, Mo, X), S) :- !,
    dinero_texto(Mo, X, D), humano(Tipo, TS),
    format(string(S), "Turno ~w: ~w en ~w = ~w.", [Tu, TS, Mo, D]).
texto_hecho(estimulo(Ta, D, H, C), S) :- !,
    minuto_texto(D, DS), minuto_texto(H, HS),
    ( C == sin_confirmar -> CS = "SIN confirmar" ; minuto_texto(C, C0), format(string(CS), "confirmado el ~w", [C0]) ),
    format(string(S), "Estímulo fronterizo de ~w % del ~w al ~w, ~w.", [Ta, DS, HS, CS]).
texto_hecho(estimulo_sin_vigencia(D, H, C), S) :- !,
    minuto_texto(D, DS), minuto_texto(H, HS), minuto_texto(C, CS),
    format(string(S), "Confirmado el ~w que NO hay estímulo del ~w al ~w.", [CS, DS, HS]).
texto_hecho(sucursal(Su, Z), S) :- !,
    format(string(S), "La sucursal ~w está en zona ~w.", [Su, Z]).
texto_hecho(reserva_cupon(C, T, Seq, M), S) :- !,
    minuto_texto(M, MS),
    format(string(S), "[~w] ~w reserva el cupón ~w con secuencia ~w.", [MS, T, C, Seq]).
texto_hecho(cortesia_capturada(T, P, Pct, X, M), S) :- !,
    minuto_texto(M, MS), humano(P, PS),
    format(string(S), "[~w] ~w captura una cortesía de ~w % sobre ~w en ~w.", [MS, X, Pct, PS, T]).
texto_hecho(promocion(Id, P, Tipo), S) :- !,
    humano(P, PS),
    format(string(S), "~w es un descuento de tipo ~w para ~w.", [Id, Tipo, PS]).
texto_hecho(total_registrado(T, X), S) :- !,
    dinero_texto(mxn, X, D),
    format(string(S), "La caja imprimió para ~w un total de ~w.", [T, D]).
texto_hecho(H, S) :- humano(H, S).

texto_suceso(abierto, "se abre el ticket") :- !.
texto_suceso(efectivo_recibido, "se registra el efectivo recibido") :- !.
texto_suceso(efectivo_devuelto, "se devuelve el efectivo al cliente") :- !.
texto_suceso(cobro_enviado(E, K, X), S) :- !,
    dinero_texto(mxn, X, D),
    format(string(S), "se envía el cobro ~w con clave ~w por ~w", [E, K, D]).
texto_suceso(aprobado(E), S) :- !, format(string(S), "el banco aprueba el envío ~w", [E]).
texto_suceso(rechazado(E), S) :- !, format(string(S), "el banco rechaza el envío ~w", [E]).
texto_suceso(sin_respuesta(E), S) :- !, format(string(S), "la terminal avisa que el envío ~w no tuvo respuesta", [E]).
texto_suceso(timbrado, "se timbra el CFDI") :- !.
texto_suceso(timbrado_fallido, "falla el timbrado (la venta ya ocurrió; la factura se emite después)") :- !.
texto_suceso(cancelado, "se ejecuta la cancelación") :- !.
texto_suceso(S0, S) :- humano(S0, S).

%!  texto_afirmacion(+Afirmacion, -String)
texto_afirmacion(venta(T, ocurrida, M, EP), S) :- !,
    minuto_texto(M, MS), humano(EP, ES),
    format(string(S), "La venta ~w OCURRIÓ el ~w (estado: ~w)", [T, MS, ES]).
texto_afirmacion(venta(T, no_ocurrida, _, EP), S) :- !,
    humano(EP, ES),
    format(string(S), "La venta ~w NO ocurrió (estado: ~w)", [T, ES]).
texto_afirmacion(venta(T, no_se_sabe, _, EP), S) :- !,
    humano(EP, ES),
    format(string(S), "NO SE SABE si la venta ~w ocurrió (estado: ~w)", [T, ES]).
texto_afirmacion(cobro_logico(K, Es, Est), S) :- !,
    humano(Es, ESs), humano(Est, EstS),
    format(string(S), "La clave ~w es un solo cobro lógico formado por los envíos ~w; desenlace: ~w", [K, ESs, EstS]).
texto_afirmacion(reintento_de_un_mismo_cobro(K, Es), S) :- !,
    humano(Es, ESs),
    format(string(S), "Los envíos ~w llevan la misma clave ~w: son un reintento del mismo cobro, no dos cargos", [ESs, K]).
texto_afirmacion(sin_respuesta_no_es_rechazo(E, Est), S) :- !,
    humano(Est, ES),
    format(string(S), "El envío ~w está en «~w»: eso no es un rechazo", [E, ES]).
texto_afirmacion(clave_distinta_a_la_del_ticket(K), S) :- !,
    format(string(S), "La clave ~w no es la del ticket: es un cobro nuevo, distinto del original", [K]).
texto_afirmacion(posible_doble_cargo(Ks), S) :- !,
    humano(Ks, KS),
    format(string(S), "Hay cobros vivos con claves distintas (~w): el banco podría cobrar más de una vez", [KS]).
texto_afirmacion(doble_cargo(Ks), S) :- !,
    humano(Ks, KS),
    format(string(S), "Se aprobaron cobros con claves distintas (~w): hay un doble cargo que reembolsar", [KS]).
texto_afirmacion(declaracion_no_prueba_el_cobro(Q, _), S) :- !,
    format(string(S), "Lo que dice ~w queda registrado, pero no prueba que el banco aprobó", [Q]).
texto_afirmacion(efectivo_en_custodia(Efe), S) :- !,
    humano(Efe, ES),
    format(string(S), "El efectivo recibido (~w) queda en custodia: no es venta ni se pierde", [ES]).
texto_afirmacion(parte_efectivo_liquidada(V), S) :- !,
    valor_texto(V, VS), format(string(S), "Parte en efectivo liquidada: ~w", [VS]).
texto_afirmacion(parte_tarjeta_liquidada(V), S) :- !,
    valor_texto(V, VS), format(string(S), "Parte con tarjeta liquidada: ~w", [VS]).
texto_afirmacion(tasa(cierta(X)), S) :- !, format(string(S), "La tasa es ~w % (cierta)", [X]).
texto_afirmacion(tasa(inferida(X)), S) :- !, format(string(S), "La tasa se INFIERE de ~w % (confirmación vieja)", [X]).
texto_afirmacion(tasa(dudosa(Xs)), S) :- !,
    humano(Xs, XS), format(string(S), "NO SE SABE la tasa: podría ser ~w %", [XS]).
texto_afirmacion(cruza_cambio_de_vigencia(A, M, RA, R), S) :- !,
    minuto_texto(A, AS), minuto_texto(M, MS), humano(RA, RAS), humano(R, RS),
    format(string(S), "El ticket se abrió el ~w (tasa al abrir: ~w) y la venta ocurrió el ~w (~w): manda el instante de la venta", [AS, RAS, MS, RS]).
texto_afirmacion(diferencia_por_redondeo(Ta, Dif, Res), S) :- !,
    humano(Res, RS),
    format(string(S), "Con ~w %, por partida y por total difieren en ~w centavo(s): los residuos por partida (centésimas de centavo: ~w) se acumulan y al redondear una sola vez suman un centavo distinto", [Ta, Dif, RS]).
texto_afirmacion(descartado(Id, P, Razon), S) :- !,
    humano(Id, IS), humano(P, PS), humano(Razon, RS),
    format(string(S), "Se descarta ~w en ~w: ~w", [IS, PS, RS]).
texto_afirmacion(aplicado(Id, P, M), S) :- !,
    humano(Id, IS), humano(P, PS), humano(M, MS),
    format(string(S), "Se aplica ~w en ~w por ~w", [IS, PS, MS]).
texto_afirmacion(esperado(Mo, M), S) :- !,
    humano(M, MS), format(string(S), "Efectivo esperado en ~w: ~w", [Mo, MS]).
texto_afirmacion(causa(Mo, Ca, M, Ts), S) :- !,
    humano(Ca, CS), humano(M, MS), humano(Ts, TS),
    format(string(S), "Parte de la diferencia en ~w la explica «~w»: ~w (tickets: ~w)", [Mo, CS, MS, TS]).
texto_afirmacion(sin_explicar(Mo, M), S) :- !,
    humano(M, MS), format(string(S), "Queda SIN EXPLICAR en ~w: ~w", [Mo, MS]).
texto_afirmacion(comparacion_en_una_moneda_descartada(Ap, Re), S) :- !,
    humano(Ap, AS), humano(Re, RS),
    format(string(S), "Convertir todo a pesos al tipo de cambio del cierre daría una diferencia de ~w, pero la real es ~w: se descarta", [AS, RS]).
texto_afirmacion(turno_de_registro(Tu), S) :- !,
    format(string(S), "El movimiento se anota en el turno ~w", [Tu]).
texto_afirmacion(corte_original_intacto(Tu, C), S) :- !,
    humano(C, CS), format(string(S), "El corte del turno original ~w (cerrado: ~w) no se modifica", [Tu, CS]).
texto_afirmacion(venta_original_se_conserva(T, M), S) :- !,
    minuto_texto(M, MS), format(string(S), "La venta ~w del ~w se conserva; la cancelación la contrarresta", [T, MS]).
texto_afirmacion(incoherencia(P), S) :- !,
    humano(P, PS), format(string(S), "Historia imposible: ~w", [PS]).
texto_afirmacion(captura_sospechosa(P, X, excede_todo_tope(Pct, Max)), S) :- !,
    humano(P, PS),
    format(string(S), "~w capturó una cortesía de ~w % sobre ~w: supera el tope de cualquier rol (~w %); parece error o abuso", [X, Pct, PS, Max]).
texto_afirmacion(cobro_sin_desenlace(K, Est), S) :- !,
    humano(Est, ES),
    format(string(S), "El cobro de la clave ~w está en «~w»: no se sabe si el banco cobró", [K, ES]).
texto_afirmacion(corte(Tu, no_se_sabe, Motivo), S) :- !,
    humano(Motivo, MS),
    format(string(S), "El corte de ~w no se puede determinar todavía: ~w", [Tu, MS]).
texto_afirmacion(total_inconsistente(Cob, Tots), S) :- !,
    humano(Cob, CS), humano(Tots, TS),
    format(string(S), "La caja cobró ~w, pero el gemelo deduce ~w", [CS, TS]).
texto_afirmacion(A, S) :- humano(A, S).

% ---------------------------------------------------------------------------
% JSON
% ---------------------------------------------------------------------------

%!  termino_json(+Termino, -JSON)
%   Listas Clave=Valor -> objeto; dinero/minuto -> objeto con texto;
%   átomos -> cadenas; otros compuestos -> {termino, texto}.
termino_json(V, null) :- var(V), !.
termino_json(dinero(Mo, C), _{moneda:Mo, centavos:C, texto:S}) :- integer(C), !,
    dinero_texto(Mo, C, S).
termino_json(minuto(M), _{minuto:M, texto:S}) :- integer(M), !,
    minuto_texto(M, S).
termino_json(tc(V), _{diezmilesimos:V, texto:S}) :- integer(V), !,
    tc_texto(V, S).
termino_json(L, D) :- es_lista_kv(L), !,
    findall(K-J, ( member(K0=V, L), clave_json(K0, K), termino_json(V, J) ), Ps0),
    findall(KT-T, ( member(K0=V, L), texto_de_valor(K0, V, L, KT, T) ), PsT),
    append(Ps0, PsT, Ps),
    dict_pairs(D, _, Ps).

%   Junto a cada valor átomo se agrega «<clave>_texto», redactado aquí, para
%   que la interfaz no tenga que convertir identificadores en texto.
texto_de_valor(K, V, L, KT, T) :-        % listas de átomos o términos: un texto por elemento
    is_list(V), V \== [], \+ es_lista_kv(V),
    forall(member(X, V), ( atom(X) ; compound(X) )),
    \+ clave_identificador(K),
    atom_concat(K, '_texto', KT),
    \+ memberchk(KT=_, L),
    !,
    maplist(humano, V, T).
texto_de_valor(K, V, L, KT, T) :-
    atom(V), V \== true, V \== false,
    \+ clave_identificador(K),
    atom_concat(K, '_texto', KT),
    \+ memberchk(KT=_, L),
    humano(V, T0), capitaliza(T0, T).

clave_identificador(K) :-
    memberchk(K, [ticket, turno, caja, cajero, sucursal, entidad, moneda, producto, clave,
                  envio, otro_ticket, promocion, partida, capturo, solicitada_por, autorizada_por,
                  caja_donde_se_pide, turno_original, turno_registro, nombre, zona, tipo_entidad,
                  aspecto, veredicto, situacion, gravedad, estado_visual, clase, valor,
                  antes, despues, antes_visual, despues_visual, corte, venta, rol]).
clave_identificador(K) :- sub_atom(K, _, _, 0, '_texto').
clave_identificador(K) :- sub_atom(K, _, _, 0, '_visual').
termino_json(L, J) :- is_list(L), !, maplist(termino_json, L, J).
termino_json(A, A) :- ( number(A) ; string(A) ), !.
termino_json(true, true) :- !.
termino_json(false, false) :- !.
termino_json(A, S) :- atom(A), !, atom_string(A, S).
termino_json(T, _{termino:TS, texto:H}) :-
    format(string(TS), "~q", [T]),
    humano(T, H).

es_lista_kv([]) :- !, fail.
es_lista_kv(L) :- is_list(L), forall(member(X, L), ( nonvar(X), X = (K=_), atom(K) )).

clave_json(K, K) :- atom(K), !.
clave_json(K, A) :- format(atom(A), "~w", [K]).

item_json(Item, D) :-
    clase_item(Item, C), !,
    texto_item(Item, T),
    format(string(TS), "~q", [Item]),
    findall(K-V, extra_item(Item, K, V), Ps),
    dict_pairs(D, _, [clase-C, texto-T, termino-TS|Ps]).
item_json(Item, _{clase:nota, texto:T, termino:TS}) :-
    humano(Item, T),
    format(string(TS), "~q", [Item]).

%   Campos separados para que la interfaz no tenga que analizar texto.
extra_item(sabido(H), minuto, MJ) :- minuto_de_hecho(H, M), termino_json(minuto(M), MJ).
extra_item(inferido(_, R, _), regla, _{id:R, texto:RT}) :- texto_regla(R, RT).
extra_item(inferido(_, _, Apoyos), apoyos, L) :- Apoyos \== [], maplist(texto_hecho, Apoyos, L).
extra_item(desconocido(Q, _), pregunta, QS) :- humano(Q, QS).
extra_item(desconocido(_, Evs), evidencias, L) :- maplist(humano, Evs, L).
extra_item(falta(Q, _, _), que, QS) :- humano(Q, QS).
extra_item(falta(_, W, _), quien, WS) :- humano(W, WS).
extra_item(falta(_, _, Alts), alternativas, N) :- length(Alts, N).
extra_item(riesgo(Si, _, _), si_se_decide, S) :- humano(Si, S).
extra_item(riesgo(_, W, _), perjudicado, S) :- humano(W, S).
extra_item(riesgo(_, _, Como), consecuencia, S) :- humano(Como, S).
extra_item(condicion(_, V, _), valor, V).
extra_item(condicion(_, V, _), valor_texto, T) :- valor_texto(V, T0), capitaliza(T0, T).
extra_item(regla(Id), regla, _{id:Id, texto:RT}) :- texto_regla(Id, RT).

texto_regla(R, T) :-
    (   regla_texto(R, T) -> true
    ;   configuracion:supuesto_regla(R, _, T) -> true
    ;   humano(R, T) ).

minuto_de_hecho(evento(_, _, M), M).
minuto_de_hecho(solicitud_cancelacion(_, _, _, M), M).
minuto_de_hecho(autorizacion(_, _, M), M).
minuto_de_hecho(declaracion(_, _, _, M), M).
minuto_de_hecho(reserva_cupon(_, _, _, M), M).
minuto_de_hecho(cortesia_capturada(_, _, _, _, M), M).

explicacion_json(Expl, J) :-
    maplist(item_json, Expl, J0),
    agrupa_por_clase(J0, J).

agrupa_por_clase(Items, _{elementos:Items, resumen:R}) :-
    findall(C, ( member(I, Items), get_dict(clase, I, C) ), Cs),
    msort(Cs, Ord),
    clumped(Ord, Pares),
    dict_pairs(R, _, Pares).

decision_json(decision(A, V, Datos, Pasos),
              _{aspecto:A, aspecto_texto:AT, veredicto:V, veredicto_texto:VT, estado_visual:EV,
                datos:DJ, pasos:PJ}) :-
    ( etiqueta_veredicto(A, V, VT) -> true ; humano(V, VT) ),
    humano(A, AT0), capitaliza(AT0, AT),
    ( estado_visual(A, V, EV) -> true ; EV = desconocido ),
    termino_json(Datos, DJ),
    maplist(paso_json, Pasos, PJ).

paso_json(P, _{texto:T, termino:TS}) :-
    humano(P, T),
    format(string(TS), "~q", [P]).
