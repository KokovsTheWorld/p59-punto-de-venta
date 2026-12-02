/*  reglas/venta.pl — Situación 1: ¿la venta ocurrió?

    Ningún hecho dice «la venta ocurrió». Se deduce de:
      - el efectivo registrado como recibido,
      - el desenlace de cada cobro LÓGICO con tarjeta (un cobro lógico = todos
        los envíos con la misma clave),
      - y la regla de ocurrencia (configuracion:supuesto_regla(ocurrencia, ...)).

    Respuestas de un envío:  aprobado | rechazado | sin_respuesta (la terminal
    avisó que no hubo respuesta) | silencio (pasó el umbral sin nada)
    | en_espera | contradictorio.
    «sin_respuesta» y «silencio» NO son «rechazado».
*/

% ---------------------------------------------------------------------------
% Envíos y respuestas
% ---------------------------------------------------------------------------

envio(T, E, K, Monto, M) :-
    hecho(evento(T, cobro_enviado(E, K, Monto), M)).

respuesta(T, E, R, M) :-
    member(R, [aprobado, rechazado, sin_respuesta]),
    Suceso =.. [R, E],
    hecho(evento(T, Suceso, M)).

%!  estado_envio(+T, +E, -Estado) is det.
estado_envio(T, E, Estado) :-
    once(envio(T, E, _, _, M0)),
    findall(R, respuesta(T, E, R, _), Rs),
    (   memberchk(aprobado, Rs), memberchk(rechazado, Rs) -> Estado = contradictorio
    ;   memberchk(aprobado, Rs)      -> Estado = aprobado
    ;   memberchk(rechazado, Rs)     -> Estado = rechazado
    ;   memberchk(sin_respuesta, Rs) -> Estado = sin_respuesta
    ;   ahora(A),
        parametro(silencio_terminal_min, S),
        A - M0 >= S                  -> Estado = silencio
    ;   Estado = en_espera
    ).

%!  claves_cobro(+T, -Claves) is det.   claves distintas usadas en los envíos
claves_cobro(T, Ks) :-
    findall(M-K, envio(T, _, K, _, M), Pares),
    keysort(Pares, Orden),
    pairs_values(Orden, Ks0),
    list_to_set(Ks0, Ks).

envios_clave(T, K, Es) :-
    findall(M-E, envio(T, E, K, _, M), Pares),
    keysort(Pares, Orden),
    pairs_values(Orden, Es).

%!  estado_clave(+T, +K, -Estado, -EnviosEstados) is det.
%   Desenlace del cobro lógico de la clave K (misma clave = mismo cobro).
estado_clave(T, K, Estado, EnviosEstados) :-
    envios_clave(T, K, Es),
    findall(E-S, ( member(E, Es), estado_envio(T, E, S) ), EnviosEstados),
    pairs_values(EnviosEstados, Ss),
    (   memberchk(contradictorio, Ss)                 -> Estado = contradictorio
    ;   memberchk(aprobado, Ss), memberchk(rechazado, Ss) -> Estado = contradictorio
    ;   memberchk(aprobado, Ss)                       -> Estado = aprobado
    ;   memberchk(rechazado, Ss)                      -> Estado = rechazado
    ;   memberchk(en_espera, Ss)                      -> Estado = en_espera
    ;   Estado = sin_desenlace
    ).

%   Sin cortes en la cabeza: correcto también si V viene ligado
%   (clave_valor3(aprobado, no_se_sabe) debe FALLAR).
clave_valor3(S, V) :-
    (   S == aprobado  -> V = si
    ;   S == rechazado -> V = no
    ;   V = no_se_sabe
    ).

claves_con_estado(T, Estado, Ks) :-
    claves_cobro(T, Todas),
    findall(K, ( member(K, Todas), estado_clave(T, K, Estado, _) ), Ks).

% ---------------------------------------------------------------------------
% Partes del pago
% ---------------------------------------------------------------------------

%!  parte_efectivo(+T, -V) is det.
parte_efectivo(T, V) :-
    (   hecho(pago(T, efectivo, _, _))
    ->  ( hecho(evento(T, efectivo_recibido, _)) -> V = si ; V = no )
    ;   V = si                       % no hay parte en efectivo que liquidar
    ).

%!  parte_tarjeta(+T, -V) is det.
%   Se liquida si ALGÚN cobro lógico fue aprobado (o3 sobre las claves).
parte_tarjeta(T, V) :-
    (   hecho(pago(T, tarjeta, _, _))
    ->  claves_cobro(T, Ks),
        (   Ks == []
        ->  V = no
        ;   findall(V1, ( member(K, Ks), estado_clave(T, K, S, _),
                          clave_valor3(S, V1) ), Vs),
            (   claves_con_estado(T, contradictorio, [_|_])
            ->  V = no_se_sabe           % una contradicción no es evidencia
            ;   alguno3(Vs, V)
            )
        )
    ;   V = si
    ).

% ---------------------------------------------------------------------------
% Ocurrencia
% ---------------------------------------------------------------------------

%!  venta_ocurrida(?T, -Valor, -Minuto) is det (por ticket).
%   Valor: si | no | no_se_sabe.  Minuto: instante de ocurrencia o ninguno.
venta_ocurrida(T, V, Min) :-
    es_ticket(T),
    (   \+ hecho(pago(T, _, _, _))
    ->  V = no
    ;   parte_efectivo(T, Ve),
        parte_tarjeta(T, Vt),
        y3(Ve, Vt, V)
    ),
    (   V == si -> instante_ocurrencia(T, Min) ; Min = ninguno ).

instante_ocurrencia(T, M) :-
    findall(X, momento_liquidacion(T, X), Xs),
    max_list(Xs, M).

momento_liquidacion(T, X) :-
    hecho(pago(T, efectivo, _, _)),
    aggregate_all(min(Y), hecho(evento(T, efectivo_recibido, Y)), X).
momento_liquidacion(T, X) :-
    once(hecho(pago(T, tarjeta, _, _))),
    aggregate_all(min(Y),
                  ( claves_con_estado(T, aprobado, Ks), member(K, Ks),
                    envio(T, E, K, _, _), respuesta(T, E, aprobado, Y) ),
                  X).

%!  estado_proceso(+T, -Estado) is det.
%   Estado de la venta con los nombres de la máquina de estados de la parte
%   Erlang (gen_statem p59_venta).
estado_proceso(T, Estado) :-
    venta_ocurrida(T, V, _),
    (   V == si
    ->  ( hecho(evento(T, cancelado, _)) -> Estado = cancelada ; Estado = pagada )
    ;   V == no_se_sabe
    ->  ( claves_con_estado(T, en_espera, [_|_]) -> Estado = procesando_pago
        ; Estado = pendiente_de_revision )
    ;   hecho(pago(T, tarjeta, _, _)),
        claves_cobro(T, [_|_]),
        claves_con_estado(T, rechazado, Rech),
        claves_cobro(T, Todas),
        msort(Rech, R1), msort(Todas, R2), R1 == R2
    ->  Estado = rechazada
    ;   Estado = abierta
    ).

%!  en_proceso(?T) is nondet.   venta sin desenlace (cuenta para el corte)
en_proceso(T) :-
    es_ticket(T),
    estado_proceso(T, E),
    memberchk(E, [abierta, procesando_pago, pendiente_de_revision]).

mercancia(pagada, entregada).
mercancia(cancelada, devuelta_al_inventario).
mercancia(procesando_pago, apartada).
mercancia(pendiente_de_revision, apartada).
mercancia(rechazada, liberada).
mercancia(abierta, en_mostrador).

%!  efectivo_recibido(+T, -Lista) is det.   [dinero(Moneda, Monto), ...]
efectivo_recibido(T, L) :-
    (   hecho(evento(T, efectivo_recibido, _))
    ->  findall(dinero(Mo, X), hecho(pago(T, efectivo, Mo, X)), L)
    ;   L = []
    ).

destino_efectivo(_, [], sin_efectivo) :- !.
destino_efectivo(pagada, _, ingresa_como_venta) :- !.
destino_efectivo(cancelada, _, ingreso_y_luego_devolucion) :- !.
destino_efectivo(rechazada, _, por_devolver_al_cliente) :- !.
destino_efectivo(_, _, en_custodia).

%!  estado_timbrado(+T, -Estado) is det.
estado_timbrado(T, Estado) :-
    (   hecho(evento(T, timbrado, _))         -> Estado = timbrado
    ;   hecho(evento(T, timbrado_fallido, _)) -> Estado = fallido
    ;   Estado = pendiente
    ).

claves_vivas(T, Ks) :-       % claves que no están rechazadas
    claves_cobro(T, Todas),
    findall(K, ( member(K, Todas), \+ estado_clave(T, K, rechazado, _) ), Ks).

%   Dos o más cobros lógicos (claves distintas) que no están rechazados y al
%   menos uno sin desenlace: podrían cobrarse ambos.
posible_doble_cargo(T, Ks) :-
    once(hecho(pago(T, tarjeta, _, _))),
    claves_vivas(T, Ks),
    Ks = [_, _|_],
    \+ doble_cargo(T, _),
    member(K, Ks), estado_clave(T, K, S, _), clave_valor3(S, no_se_sabe),
    !.

doble_cargo(T, Ks) :-
    claves_con_estado(T, aprobado, Ks),
    Ks = [_, _|_].

% ---------------------------------------------------------------------------
% Decisión: aspecto «venta»
% ---------------------------------------------------------------------------

veredicto_venta(si, ocurrida).
veredicto_venta(no, no_ocurrida).
veredicto_venta(no_se_sabe, no_se_sabe).

decide_venta(T, decision(venta, Ver, Datos, Pasos), Expl) :-
    venta_ocurrida(T, V, Min),
    veredicto_venta(V, Ver),
    estado_proceso(T, EP),
    mercancia(EP, Merc),
    efectivo_recibido(T, Efe),
    destino_efectivo(EP, Efe, Destino),
    estado_timbrado(T, Timb),
    claves_cobro(T, Ks),
    findall([clave=K, envios=EsEst, estado=S, misma_clave_que_el_ticket=Mismo],
            ( member(K, Ks), estado_clave(T, K, S, EsEst),
              ( ticket_clave(T, K) -> Mismo = si ; Mismo = no ) ),
            Cobros),
    (   hecho(pago(T, tarjeta, Mo, MT)) -> Tarjeta = dinero(Mo, MT) ; Tarjeta = ninguna ),
    (   posible_doble_cargo(T, KsD) -> RiesgoDoble = si(KsD)
    ;   doble_cargo(T, KsD)         -> RiesgoDoble = ocurrido(KsD)
    ;   RiesgoDoble = no ),
    (   integer(Min) -> Ocurrio = minuto(Min) ; V == no_se_sabe -> Ocurrio = desconocido ; Ocurrio = no_aplica ),
    Datos = [ estado_proceso = EP,
              ocurrio_en = Ocurrio,
              efectivo_recibido = Efe,
              destino_efectivo = Destino,
              tarjeta_solicitada = Tarjeta,
              cobros = Cobros,
              riesgo_doble_cargo = RiesgoDoble,
              mercancia = Merc,
              timbrado = Timb ],
    pasos_venta(T, EP, Efe, Timb, RiesgoDoble, Pasos),
    explicacion_venta(T, V, Min, EP, Expl).

pasos_venta(_, pagada, _, Timb, Doble, Pasos) :-
    Base = [entregar_mercancia],
    (   Timb == pendiente -> P1 = [timbrar_cfdi]
    ;   Timb == fallido   -> P1 = [reintentar_timbrado_la_venta_ya_ocurrio]
    ;   P1 = [] ),
    (   Doble = ocurrido(Ks) -> P2 = [reembolsar_cobro_duplicado(Ks)] ; P2 = [] ),
    append([Base, P1, P2], Pasos).
pasos_venta(_, cancelada, _, _, _, [ninguno_venta_cancelada_ver_aspecto_cancelacion]).
pasos_venta(T, EP, Efe, _, Doble, Pasos) :-
    memberchk(EP, [pendiente_de_revision, procesando_pago]),
    claves_cobro(T, Ks),
    findall(K, ( member(K, Ks), \+ estado_clave(T, K, rechazado, _) ), Vivas),
    findall(consultar_al_banco_la_clave(K), member(K, Vivas), Consultas),
    (   Efe == [] -> PE = [] ; PE = [resguardar_efectivo_en_custodia(Efe)] ),
    (   EP == procesando_pago -> PEsp = [esperar_respuesta_de_la_terminal] ; PEsp = [] ),
    (   claves_con_estado(T, contradictorio, [_|_]) -> PC = [revisar_bitacora_de_la_terminal] ; PC = [] ),
    (   Doble = si(_) -> PD = [no_reintentar_con_clave_nueva] ; PD = [] ),
    append([[retener_mercancia], PE, PEsp, Consultas, PC, PD,
            [entregar_solo_con_aprobacion_confirmada]], Pasos).
pasos_venta(_, rechazada, Efe, _, _, Pasos) :-
    (   Efe == [] -> PE = [] ; PE = [devolver_efectivo_al_cliente(Efe)] ),
    append([[liberar_mercancia], PE, [ofrecer_otra_forma_de_pago]], Pasos).
pasos_venta(_, abierta, _, _, _, [completar_el_cobro]).

explicacion_venta(T, V, Min, EP, Expl) :-
    findall(sabido(H), ( H = ticket(T, _, _), hecho(H) ), S0),
    findall(sabido(H), ( H = pago(T, _, _, _), hecho(H) ), S1),
    eventos_ticket(T, Evs),
    findall(sabido(H), member(H, Evs), S2),
    findall(sabido(H), ( H = declaracion(T, _, _, _), hecho(H) ), S3),
    claves_cobro(T, Ks),
    findall(I, ( member(K, Ks), item_clave(T, K, I) ), IClaves),
    flatten_items(IClaves, ICl),
    findall(I, item_partes(T, I), IPartes),
    items_reglas_venta(T, RIds),
    findall(regla(R), member(R, RIds), Reglas),
    item_conclusion_venta(T, V, Min, EP, IConc),
    findall(I, item_desconocido_venta(T, I), IDesc),
    findall(I, item_riesgo_venta(T, V, I), IRiesgo),
    findall(I, item_falta_venta(T, I), IFalta),
    append([S0, S1, S2, S3, Reglas, ICl, IPartes, [IConc], IDesc, IRiesgo, IFalta], Expl).

flatten_items(Ls, Is) :- append(Ls, Is).

item_clave(T, K, Items) :-
    estado_clave(T, K, S, EsEst),
    pairs_keys(EsEst, Es),
    findall(evento(T, cobro_enviado(E, K, Mo), M), envio(T, E, K, Mo, M), Apoyos),
    I1 = inferido(cobro_logico(K, Es, S), misma_clave_mismo_cobro, Apoyos),
    (   Es = [_, _|_]
    ->  I2 = [inferido(reintento_de_un_mismo_cobro(K, Es), misma_clave_mismo_cobro, Apoyos)]
    ;   I2 = [] ),
    findall(inferido(sin_respuesta_no_es_rechazo(E, SE), sin_respuesta_no_es_rechazo, []),
            ( member(E-SE, EsEst), memberchk(SE, [sin_respuesta, silencio]) ),
            I3),
    (   \+ ticket_clave(T, K)
    ->  I4 = [inferido(clave_distinta_a_la_del_ticket(K), claves_distintas_cobros_distintos, [])]
    ;   I4 = [] ),
    append([[I1], I2, I3, I4], Items).

item_partes(T, inferido(parte_efectivo_liquidada(V), ocurrencia, Apoyos)) :-
    hecho(pago(T, efectivo, _, _)),
    parte_efectivo(T, V),
    findall(evento(T, efectivo_recibido, M), hecho(evento(T, efectivo_recibido, M)), Apoyos).
item_partes(T, inferido(parte_tarjeta_liquidada(V), ocurrencia, [])) :-
    hecho(pago(T, tarjeta, _, _)),
    parte_tarjeta(T, V).
item_partes(T, inferido(posible_doble_cargo(Ks), claves_distintas_cobros_distintos, [])) :-
    posible_doble_cargo(T, Ks).
item_partes(T, inferido(doble_cargo(Ks), claves_distintas_cobros_distintos, [])) :-
    doble_cargo(T, Ks).
item_partes(T, inferido(declaracion_no_prueba_el_cobro(Q, A), dicho_no_es_evidencia, [declaracion(T, Q, A, M)])) :-
    hecho(declaracion(T, Q, A, M)).
item_partes(T, inferido(efectivo_en_custodia(Efe), efectivo_no_se_pierde, [])) :-
    efectivo_recibido(T, Efe), Efe \== [],
    estado_proceso(T, EP),
    memberchk(EP, [pendiente_de_revision, procesando_pago]).

items_reglas_venta(T, Ids) :-
    findall(R, regla_venta_aplica(T, R), Ids0),
    list_to_set(Ids0, Ids).

regla_venta_aplica(_, ocurrencia).
regla_venta_aplica(T, sin_respuesta_no_es_rechazo) :-
    claves_cobro(T, Ks), member(K, Ks), estado_clave(T, K, _, EE),
    member(_-S, EE), memberchk(S, [sin_respuesta, silencio]).
regla_venta_aplica(T, misma_clave_mismo_cobro) :-
    claves_cobro(T, Ks), member(K, Ks), envios_clave(T, K, [_, _|_]).
regla_venta_aplica(T, claves_distintas_cobros_distintos) :-
    claves_cobro(T, [_, _|_]).
regla_venta_aplica(T, dicho_no_es_evidencia) :-
    hecho(declaracion(T, _, _, _)).
regla_venta_aplica(T, efectivo_no_se_pierde) :-
    hecho(pago(T, efectivo, _, _)).

item_conclusion_venta(T, V, Min, EP, inferido(venta(T, Ver, Min, EP), ocurrencia, [])) :-
    veredicto_venta(V, Ver).

item_desconocido_venta(T, desconocido(resultado_del_cobro(K),
                                      [respuesta_del_banco_para_la_clave(K),
                                       comprobante_de_la_terminal_con_numero_de_autorizacion(K),
                                       reporte_de_cierre_de_la_terminal])) :-
    claves_cobro(T, Ks), member(K, Ks),
    estado_clave(T, K, S, _),
    clave_valor3(S, no_se_sabe).

item_riesgo_venta(T, no_se_sabe, I) :-
    (   I = riesgo(declarar_ocurrida_sin_aprobacion, tienda,
                   entrega_la_mercancia_sin_cobro_confirmado)
    ;   I = riesgo(declarar_no_ocurrida_si_el_banco_si_cobro, cliente,
                   queda_cobrado_sin_llevarse_la_mercancia)
    ;   posible_doble_cargo(T, Ks),
        I = riesgo(cobrar_otra_vez_con_otra_clave(Ks), cliente, podria_pagar_dos_veces)
    ).
item_riesgo_venta(_, si, riesgo(tratarla_como_no_ocurrida, cliente,
                                pago_y_no_recibe_mercancia_ni_comprobante)).
item_riesgo_venta(_, no, riesgo(tratarla_como_ocurrida, tienda,
                                entrega_mercancia_sin_cobro)).

item_falta_venta(T, falta(desenlace_del_cobro(K), banco_adquirente,
                          [ [+evento(T, aprobado(EU), A)],
                            [+evento(T, rechazado(EU), A)] ])) :-
    claves_cobro(T, Ks), member(K, Ks),
    estado_clave(T, K, S, _),
    clave_valor3(S, no_se_sabe),
    envios_clave(T, K, Es), last(Es, EU),
    ahora(A).
