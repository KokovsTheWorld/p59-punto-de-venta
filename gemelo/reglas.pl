/*  reglas.pl — El gemelo: reglas de decisión y contrato lógico.

    Contrato (CONTEXTO_AGENTES.md):
      decide(+Entidad, -Decision, -Explicacion)
      situacion(?Entidad, ?Situacion, -Evidencia)

    Decision = decision(Aspecto, Veredicto, Datos, Pasos)
      Aspecto    venta | tasa | descuentos | cancelacion   (ticket)
                 corte                                     (turno)
      Veredicto  la determinación en tres valores (p. ej. ocurrida |
                 no_ocurrida | no_se_sabe; cuadra | no_cuadra | no_se_sabe)
      Datos      lista Clave = Valor con el detalle deducido
      Pasos      siguientes pasos válidos, en orden

    Al pedir más soluciones, decide/3 entrega los demás aspectos de la misma
    entidad: cada solución es una decisión distinta y ninguna se repite.

    Explicacion = lista de elementos:
      sabido(Hecho)                      hecho registrado
      regla(Id)                          regla aplicada (texto en explicaciones.pl)
      inferido(Afirmacion, Regla, Apoyos) deducción y los hechos que la sostienen
      desconocido(Que, Evidencias)       lo que no se sabe y qué lo resolvería
      condicion(Id, Valor, Detalle)      condición evaluada en tres valores
      falta(Que, QuienPuede, Alternativas) qué tendría que pasar para cambiar
                                         la decisión (Alternativas: listas de
                                         cambios para suponiendo/2)
      riesgo(SiSeDecide, Perjudicado, Como) a quién se le falla si se equivoca
      nota(Id)                           aclaración

    Los archivos de reglas/ se INCLUYEN (no son módulos aparte): dependen unos
    de otros (la tasa usa el instante de la venta, el corte usa la venta y la
    cancelación...), y así no hay importaciones circulares.
*/
:- module(reglas,
          [ decide/3,
            situacion/3,
            entidad/2,
            aspecto/3,
            situacion_tipo/3,
            faltante/3,
            % lógica de tres valores
            y3/3, o3/3, no3/2, todos3/2, alguno3/2,
            % estructura
            es_ticket/1, es_turno/1, ticket_turno/2, ticket_caja/2,
            ticket_sucursal/2, ticket_zona/2, ticket_cajero/2,
            tickets_de_turno/2, turno_en/3, turno_actual/2, turno_sucursal/2,
            eventos_ticket/2, tc_vigente/4, apertura/2,
            % venta
            venta_ocurrida/3, estado_proceso/2, en_proceso/1, estado_clave/4,
            estado_envio/3, claves_cobro/2, estado_timbrado/2,
            % corte
            conteo_que_cuadraria/4, efectivo_en_gaveta/4,
            % historia
            incoherencia/2
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(aggregate)).
:- use_module(library(pairs)).
:- use_module(library(clpfd)).
:- use_module(hechos).
:- use_module(configuracion).

:- discontiguous aspecto/3, decide_aspecto/4, detecta/3, situacion_tipo/3.

:- include('reglas/comunes.pl').
:- include('reglas/venta.pl').
:- include('reglas/pagos.pl').
:- include('reglas/descuentos.pl').
:- include('reglas/impuestos.pl').
:- include('reglas/cancelacion.pl').
:- include('reglas/corte.pl').
:- include('reglas/historia.pl').

% ---------------------------------------------------------------------------
% Entidades
% ---------------------------------------------------------------------------

%!  entidad(?Entidad, ?Tipo) is nondet.
entidad(E, ticket) :- hecho(ticket(E, _, _)).
entidad(E, turno)  :- hecho(turno(E, _, _, _, _)).

% ---------------------------------------------------------------------------
% decide/3
% ---------------------------------------------------------------------------

%!  decide(?Entidad, -Decision, -Explicacion) is nondet.
decide(E, Decision, Explicacion) :-
    entidad(E, Tipo),
    aspecto(Tipo, E, Aspecto),
    once(decide_aspecto(Aspecto, E, Decision, Explicacion)).

%!  aspecto(+Tipo, +Entidad, -Aspecto) is nondet.
%   Qué decisiones aplican a cada entidad.
aspecto(ticket, _, venta).
aspecto(ticket, _, tasa).
aspecto(ticket, T, descuentos)  :- tiene_descuentos_que_evaluar(T).
aspecto(ticket, T, cancelacion) :- once(hecho(solicitud_cancelacion(T, _, _, _))).
aspecto(turno, _, corte).

decide_aspecto(venta, T, D, X)       :- decide_venta(T, D, X).
decide_aspecto(tasa, T, D, X)        :- decide_tasa(T, D, X).
decide_aspecto(descuentos, T, D, X)  :- decide_descuentos(T, D, X).
decide_aspecto(cancelacion, T, D, X) :- decide_cancelacion(T, D, X).
decide_aspecto(corte, Tu, D, X)      :- decide_corte(Tu, D, X).

% ---------------------------------------------------------------------------
% situacion/3 — consultable en ambas direcciones
% ---------------------------------------------------------------------------

%!  situacion(?Entidad, ?Situacion, -Evidencia) is nondet.
%   Con Entidad ligada: sus situaciones. Con Situacion ligada: las entidades
%   que la cumplen. Cada par (Entidad, Situacion) aparece una sola vez.
situacion(E, S, Evidencia) :-
    situacion_tipo(S, Tipo, _),
    entidad(E, Tipo),
    once(detecta(S, E, Evidencia)).

%!  situacion_tipo(?Situacion, ?TipoEntidad, ?Descripcion)
situacion_tipo(cobro_dudoso, ticket,
    'Un cobro con tarjeta sin desenlace: no se sabe si el banco cobró.').
situacion_tipo(reintento_duplicado, ticket,
    'Dos o más envíos con la misma clave: son un solo cobro repetido.').
situacion_tipo(posible_doble_cargo, ticket,
    'Dos cobros con claves distintas sin desenlace: podrían cobrarse los dos.').
situacion_tipo(doble_cargo, ticket,
    'Dos cobros con claves distintas aprobados: se cobró dos veces.').
situacion_tipo(venta_ocurrida, ticket,
    'La venta ocurrió: todas sus formas de pago están liquidadas.').
situacion_tipo(venta_no_ocurrida, ticket,
    'La venta no ocurrió (rechazada o sin cobrar).').

detecta(cobro_dudoso, T, [inferido(cobro_sin_desenlace(K, S), sin_respuesta_no_es_rechazo, Apoyos)]) :-
    claves_cobro(T, Ks), member(K, Ks),
    estado_clave(T, K, S, _),
    memberchk(S, [sin_desenlace, contradictorio]),
    findall(evento(T, Su, M), ( hecho(evento(T, Su, M)), suceso_de_clave(T, Su, K) ), Apoyos).
detecta(reintento_duplicado, T, [inferido(reintento_de_un_mismo_cobro(K, Es), misma_clave_mismo_cobro, Apoyos)]) :-
    claves_cobro(T, Ks), member(K, Ks),
    envios_clave(T, K, Es), Es = [_, _|_],
    findall(evento(T, cobro_enviado(E, K, Mo), M), envio(T, E, K, Mo, M), Apoyos).
detecta(posible_doble_cargo, T, [inferido(posible_doble_cargo(Ks), claves_distintas_cobros_distintos, [])]) :-
    posible_doble_cargo(T, Ks).
detecta(doble_cargo, T, [inferido(doble_cargo(Ks), claves_distintas_cobros_distintos, [])]) :-
    doble_cargo(T, Ks).
detecta(venta_ocurrida, T, [inferido(venta(T, ocurrida, M, EP), ocurrencia, [])]) :-
    venta_ocurrida(T, si, M),
    estado_proceso(T, EP).
detecta(venta_no_ocurrida, T, [inferido(venta(T, no_ocurrida, ninguno, EP), ocurrencia, [])]) :-
    venta_ocurrida(T, no, _),
    estado_proceso(T, EP).

situacion_tipo(tasa_dudosa, ticket,
    'No se sabe qué tasa de IVA lleva la venta: la vigencia del estímulo no está confirmada.').
situacion_tipo(tasa_inferida, ticket,
    'La tasa se infiere de una confirmación que ya es vieja: conviene reconfirmar.').
situacion_tipo(descuento_no_elegible, ticket,
    'Un descuento capturado, presentado o de temporada se descartó; cada uno con su razón.').
situacion_tipo(tope_excedido, ticket,
    'Una cortesía supera el tope del rol de quien la capturó y no tiene autorización vigente.').
situacion_tipo(captura_sospechosa, ticket,
    'Una cortesía supera el tope de cualquier rol: parece error de captura o abuso.').
situacion_tipo(cancelacion_pendiente, ticket,
    'Se pidió una cancelación que todavía no procede.').
situacion_tipo(total_inconsistente, ticket,
    'El total que imprimió la caja no coincide con ninguno de los que deduce el gemelo.').

detecta(tasa_dudosa, T, [inferido(tasa(R), vigencia_del_estimulo, F)]) :-
    tasa_ticket(T, R, Info), R = dudosa(_), memberchk(fundamento=F, Info).
detecta(tasa_inferida, T, [inferido(tasa(R), vigencia_del_estimulo, F)]) :-
    tasa_ticket(T, R, Info), R = inferida(_), memberchk(fundamento=F, Info).
detecta(descuento_no_elegible, T, Ev) :-
    tiene_descuentos_que_evaluar(T),
    analisis_descuentos(T, descuentos(_, _, Des, _)),
    findall(inferido(descartado(Id, P, Razon), elegibilidad_de_descuentos, []),
            ( member(D, Des), memberchk(promocion=Id, D), memberchk(partida=P, D), memberchk(razon=Razon, D) ),
            Ev),
    Ev \== [].
detecta(tope_excedido, T, Ev) :-
    tiene_descuentos_que_evaluar(T),
    analisis_descuentos(T, descuentos(_, _, Des, _)),
    findall(inferido(descartado(cortesia, P, Razon), tope_por_rol, [cortesia_capturada(T, P, Pct, X, M)]),
            ( member(D, Des), memberchk(tipo=cortesia, D), memberchk(partida=P, D), memberchk(razon=Razon, D),
              hecho(cortesia_capturada(T, P, Pct, X, M)) ),
            Ev),
    Ev \== [].
detecta(captura_sospechosa, T, Ev) :-
    tiene_descuentos_que_evaluar(T),
    analisis_descuentos(T, descuentos(_, _, Des, _)),
    findall(inferido(captura_sospechosa(P, X, Razon), tope_por_rol, []),
            ( member(D, Des), memberchk(sospechosa=si, D), memberchk(partida=P, D),
              memberchk(capturo=X, D), memberchk(razon=Razon, D) ),
            Ev),
    Ev \== [].
detecta(cancelacion_pendiente, T, Ev) :-
    once(hecho(solicitud_cancelacion(T, _, _, _))),
    \+ hecho(evento(T, cancelado, _)),
    condiciones_cancelacion(T, Conds),
    findall(C, ( member(C, Conds), C = condicion(_, V, _), V \== si ), Ev),
    Ev \== [].
detecta(total_inconsistente, T, [inferido(total_inconsistente(dinero(mxn, Cob), Totales), redondeo_por_partida_y_por_total, [total_registrado(T, Cob)])]) :-
    total_cobrado(T, Cob),
    tasa_ticket(T, R, _), R \== no_aplica,
    tasas_candidatas(R, Cands),
    findall(Ta-Tot, ( member(Ta, Cands), desglose(T, Ta, D),
                      parametro(metodo_redondeo_oficial, Met), metodo_total(Met, D, Tot) ), Totales),
    \+ memberchk(_-Cob, Totales).

situacion_tipo(corte_pendiente, turno,
    'El corte no se puede determinar todavía: hay ventas en proceso o falta el conteo.').
situacion_tipo(corte_no_cuadra, turno,
    'El corte no cuadra: queda una diferencia sin explicar fuera de tolerancia.').

detecta(corte_pendiente, Tu, [inferido(corte(Tu, no_se_sabe, Motivo), invariante_corte, [])]) :-
    decide_corte(Tu, decision(corte, no_se_sabe, Datos, _), _),
    memberchk(motivo=Motivo, Datos).
detecta(corte_no_cuadra, Tu, [inferido(sin_explicar(Mon, SE), invariante_corte, [])|Resto]) :-
    decide_corte(Tu, decision(corte, no_cuadra, Datos, _), _),
    memberchk(por_moneda=PM, Datos),
    findall(inferido(sin_explicar(M2, S2), invariante_corte, []),
            ( member(A, PM), memberchk(dentro_de_tolerancia=no, A),
              memberchk(moneda=M2, A), memberchk(sin_explicar=S2, A) ), [inferido(sin_explicar(Mon, SE), _, _)|Resto]).

suceso_de_clave(_, cobro_enviado(_, K, _), K).
suceso_de_clave(T, Suceso, K) :-
    Suceso =.. [R, E],
    memberchk(R, [aprobado, rechazado, sin_respuesta]),
    envio(T, E, K, _, _).

% ---------------------------------------------------------------------------
% Qué falta (consulta al revés)
% ---------------------------------------------------------------------------

%!  faltante(?Entidad, ?Aspecto, -Elemento) is nondet.
%   Lo que tendría que pasar o saberse para que cambie una decisión: los
%   elementos falta/3, desconocido/2 y las condiciones que no se cumplen.
faltante(E, Aspecto, Item) :-
    decide(E, decision(Aspecto, _, _, _), X),
    member(Item, X),
    es_faltante(Item).

es_faltante(falta(_, _, _)).
es_faltante(desconocido(_, _)).
es_faltante(condicion(_, V, _)) :- V \== si.
