/*  consultas.pl — Las cinco preguntas de «Por qué no basta un script»,
    las hipótesis y las vistas de datos que usa la API.

    Ninguna pregunta tiene una regla propia: todas son consultas sobre
    decide/3, situacion/3, faltante/3 y suponiendo/2.

      1. ¿Se puede cerrar el corte de la caja 2?          decisión
      2. ¿Por qué el cupón no se aplicó al ticket 7?      explicación
      3. ¿Qué tickets del turno siguen en duda?           todas las respuestas
      4. ¿Qué tendría que pasar para que proceda esa
         cancelación?                                     la pregunta al revés
      5. ¿Qué pasaría si el cobro dudoso resulta
         rechazado?                                       hipótesis
*/
:- module(consultas,
          [ pregunta/4,             % ?N, ?Texto, ?Tipo, ?ParametrosPorOmision
            responde/3,             % +N, +Parametros, -Respuesta
            tickets_en_duda/2,      % ?Turno, -Tickets
            hipotesis/3,            % +Tipo, +Ticket, -Cambios
            que_pasaria_si/3,       % +Cambios, +Entidades, -Comparacion
            verifica_alternativas/4,% +Entidad, +Aspecto, +Falta, -Verificacion
            % vistas de datos para la API
            estado_general/1, cajas/1, lista_tickets/1, lista_turnos/1,
            ficha_ticket/2, ficha_turno/2, lista_situaciones/3,
            decisiones/2, supuestos/1, desenlaces_verificados/2, verifica_falta/5,
            explica/1, explica/2     % +Entidad [, +Aspecto]   impresión legible
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(aggregate)).
:- use_module(library(occurs)).
:- use_module(hechos).
:- use_module(configuracion).
:- use_module(reglas).
:- use_module(explicaciones).

:- discontiguous responde_/3.

% ---------------------------------------------------------------------------
% Las cinco preguntas
% ---------------------------------------------------------------------------

pregunta(1, '¿Se puede cerrar el corte de la caja 2?', decision, [caja=c2]).
pregunta(2, '¿Por qué el cupón no se aplicó al ticket 7?', explicacion, [ticket=t07, promocion=cupon_c15]).
pregunta(3, '¿Qué tickets del turno siguen en duda?', todas_las_respuestas, [turno=abiertos]).
pregunta(4, '¿Qué tendría que pasar para que proceda esa cancelación?', pregunta_al_reves, [ticket=t10]).
pregunta(5, '¿Qué pasaría si el cobro dudoso resulta rechazado?', hipotesis, [ticket=t03]).

%!  responde(+N, +Parametros, -Respuesta) is semidet.
%   Añade respuesta_texto: la respuesta redactada en español por Prolog.
responde(N, Params, R) :-
    once(responde_(N, Params, R0)),
    ( texto_respuesta(N, R0, Txt) -> true ; Txt = "" ),
    R0 = [P|Resto],
    R = [P, respuesta_texto=Txt|Resto].

texto_respuesta(1, R, S) :-
    memberchk(caja=C, R), memberchk(turno=Tu, R), memberchk(respuesta=Puede, R),
    memberchk(corte=V, R), memberchk(motivo=M, R), memberchk(cajero_puede_irse=I, R),
    humano(Puede, PS0), capitaliza(PS0, PS), humano(V, VS), humano(M, MS),
    humano(I, IS0), capitaliza(IS0, IS),
    format(string(S), "¿Se puede cerrar? ~w. El corte de la caja ~w (turno ~w) está en «~w» por ~w. ¿La cajera puede irse? ~w.",
           [PS, C, Tu, VS, MS, IS]).
texto_respuesta(2, R, S) :-
    memberchk(ticket=T, R), memberchk(promocion=P, R), memberchk(respuesta=Resp, R),
    memberchk(cadena=Cad, R),
    (   Cad = [_|_]
    ->  memberchk(otro_ticket=T0, Cad), memberchk(caja=C0, Cad), memberchk(ocurrio_en=M0, Cad),
        humano(M0, MS),
        format(string(S), "No se aplicó a ~w: ~w es de un solo uso y ya lo consumió el ticket ~w (caja ~w), que lo reservó antes y cuya venta ocurrió el ~w. Aplicarlo otra vez lo usaría dos veces.",
               [T, P, T0, C0, MS])
    ;   humano(Resp, RS), format(string(S), "~w en ~w: ~w.", [P, T, RS])
    ).
texto_respuesta(3, R, S) :-
    memberchk(respuesta=Ts, R), memberchk(detalle=D, R),
    (   Ts == []
    ->  S = "Ningún ticket de esos turnos sigue en duda."
    ;   findall(X, ( member(L, D), memberchk(ticket=T, L), memberchk(caja=C, L),
                     memberchk(falta=F, L), humano(F, FS),
                     format(string(X), "~w (caja ~w; falta: ~w)", [T, C, FS]) ), Xs),
        atomic_list_concat(Xs, '; ', A),
        format(string(S), "Siguen en duda: ~w.", [A])
    ).
texto_respuesta(4, R, S) :-
    memberchk(ticket=T, R), memberchk(respuesta=V, R), memberchk(verificacion=Vs, R),
    humano(V, VS),
    (   Vs == []
    ->  format(string(S), "La cancelación de ~w: ~w. No hay nada pendiente que la haga cambiar.", [T, VS])
    ;   findall(X, ( member(L, Vs), memberchk(falta=F, L), memberchk(cambio=Cm, L),
                     memberchk(veredicto_resultante=VR, L),
                     humano(F, FS), humano(Cm, CS), humano(VR, VRS),
                     format(string(X), "falta ~w; si ocurre (~w), la decisión sería «~w»", [FS, CS, VRS]) ), Xs),
        atomic_list_concat(Xs, '; ', A),
        format(string(S), "Hoy la cancelación de ~w: ~w. Para que proceda: ~w (verificado como hipótesis, sin tocar los hechos).", [T, VS, A])
    ).
texto_respuesta(5, R, S) :-
    memberchk(ticket=T, R), memberchk(respuesta=Comp, R), memberchk(hechos_originales_intactos=I, R),
    findall(X, ( member(L, Comp), memberchk(cambia=si, L),
                 memberchk(entidad=E, L), memberchk(aspecto=A, L), memberchk(antes=V1, L), memberchk(despues=V2, L),
                 humano(A, AS), humano(V1, V1S), humano(V2, V2S),
                 format(string(X), "~w de ~w pasa de «~w» a «~w»", [AS, E, V1S, V2S]) ), Xs),
    atomic_list_concat(Xs, '; ', Ca),
    humano(I, IS),
    format(string(S), "Si el cobro dudoso de ~w resulta rechazado: ~w. ¿Hechos originales intactos? ~w.", [T, Ca, IS]).

param(Clave, Params, Defecto, Valor) :-
    ( memberchk(Clave=V0, Params) -> Valor = V0 ; Valor = Defecto ).

%   Respuesta: lista Clave=Valor. Las claves «decision» y «explicacion»
%   llevan términos del gemelo sin traducir (la API los convierte).

% 1 — Decisión ----------------------------------------------------------------
responde_(1, Params, R) :-
    pregunta(1, Texto, Tipo, Def),
    param(caja, Params, _, Caja0), ( var(Caja0) -> memberchk(caja=Caja, Def) ; Caja = Caja0 ),
    turno_actual(Caja, Tu),
    decide(Tu, decision(corte, V, Datos, Pasos), X), !,
    memberchk(puede_cerrarse=Puede, Datos),
    memberchk(cajero_puede_irse=Irse, Datos),
    memberchk(motivo=Motivo, Datos),
    R = [ pregunta = Texto, tipo = Tipo,
          consulta = "turno_actual(Caja, Tu), decide(Tu, decision(corte, V, Datos, Pasos), X)",
          caja = Caja, turno = Tu,
          respuesta = Puede, corte = V, motivo = Motivo, cajero_puede_irse = Irse,
          decision = decision(corte, V, Datos, Pasos),
          explicacion = X ].

% 2 — Explicación -------------------------------------------------------------
responde_(2, Params, R) :-
    pregunta(2, Texto, Tipo, Def),
    memberchk(ticket=TD, Def), memberchk(promocion=PD, Def),
    param(ticket, Params, TD, T), param(promocion, Params, PD, P),
    decide(T, decision(descuentos, V, Datos, Pasos), X), !,
    memberchk(descartados=Des, Datos),
    (   member(D, Des), memberchk(promocion=P, D)
    ->  memberchk(razon=Razon, D), memberchk(que_falta=Falta, D),
        Respuesta = no_se_aplico(Razon), Descartado = D
    ;   memberchk(aplicados=Ap, Datos), member(A, Ap), memberchk(promocion=P, A)
    ->  Respuesta = si_se_aplico, Falta = nada, Descartado = A
    ;   Respuesta = no_se_presento_en_este_ticket, Falta = presentarlo, Descartado = []
    ),
    include(menciona(P), X, XP),
    cadena_del_cupon(Respuesta, Cadena),
    R = [ pregunta = Texto, tipo = Tipo,
          consulta = "decide(T, decision(descuentos, V, Datos, Pasos), X), member(D, Descartados), memberchk(promocion=P, D)",
          ticket = T, promocion = P,
          respuesta = Respuesta, que_falta = Falta, detalle = Descartado,
          cadena = Cadena,
          decision = decision(descuentos, V, Datos, Pasos),
          explicacion = XP ].

menciona(P, Item) :- sub_term(S, Item), S == P, !.
menciona(_, regla(R)) :- memberchk(R, [elegibilidad_de_descuentos, desempate_de_descuentos, cupon_un_solo_uso]).

%   Por qué el cupón ya no estaba: la otra venta lo aplicó y ocurrió.
cadena_del_cupon(no_se_aplico(no_elegible(Rs)), Cadena) :-
    member(cond(uso_unico, _, usado_por(T0)), Rs), !,
    decide(T0, decision(venta, V0, D0, _), _), !,
    memberchk(ocurrio_en=M0, D0),
    decide(T0, decision(descuentos, _, DD0, _), _), !,
    memberchk(aplicados=Ap0, DD0),
    ticket_caja(T0, C0),
    Cadena = [ otro_ticket = T0, caja = C0, venta_del_otro_ticket = V0, ocurrio_en = M0,
               el_otro_ticket_lo_aplico = Ap0 ].
cadena_del_cupon(_, []).

% 3 — Todas las respuestas ----------------------------------------------------
%!  tickets_en_duda(?Turno, -Tickets) is det.
tickets_en_duda(Tu, Ts) :-
    findall(T, ( ticket_turno(T, Tu), decide(T, decision(venta, no_se_sabe, _, _), _) ), Ts0),
    sort(Ts0, Ts).

responde_(3, Params, R) :-
    pregunta(3, Texto, Tipo, _),
    param(turno, Params, abiertos, TuP),
    (   TuP == abiertos
    ->  findall(Tu, ( es_turno(Tu), hecho(turno(Tu, _, _, _, abierto)) ), Turnos)
    ;   es_turno(TuP), Turnos = [TuP]
    ),
    findall([ticket=T, turno=Tu, caja=C, estado=EP, porque=Por, falta=Faltas],
            ( member(Tu, Turnos), tickets_en_duda(Tu, Ts), member(T, Ts),
              ticket_caja(T, C), estado_proceso(T, EP),
              once(decide(T, decision(venta, _, _, _), XT)),
              findall(A, member(inferido(A, _, _), XT), As), last(As, Por),
              findall(Q, member(falta(Q, _, _), XT), Faltas) ),
            Lista),
    findall(T, ( member(L, Lista), memberchk(ticket=T, L) ), Tickets),
    R = [ pregunta = Texto, tipo = Tipo,
          consulta = "findall(T, (ticket_turno(T, Tu), decide(T, decision(venta, no_se_sabe, _, _), _)), Ts)",
          turnos = Turnos, respuesta = Tickets, detalle = Lista ].

% 4 — La pregunta al revés ----------------------------------------------------
responde_(4, Params, R) :-
    pregunta(4, Texto, Tipo, Def),
    memberchk(ticket=TD, Def), param(ticket, Params, TD, T),
    decide(T, decision(cancelacion, V, Datos, Pasos), X), !,
    findall(F, faltante(T, cancelacion, F), Faltantes),
    findall(Ver, ( member(F, Faltantes), F = falta(_, _, _),
                   verifica_alternativas(T, cancelacion, F, Ver) ), Verificaciones0),
    append(Verificaciones0, Verificaciones),
    R = [ pregunta = Texto, tipo = Tipo,
          consulta = "faltante(T, cancelacion, F), suponiendo(Alternativa, decide(T, decision(cancelacion, V2, _, _), _))",
          ticket = T, respuesta = V, faltantes = Faltantes,
          verificacion = Verificaciones,
          decision = decision(cancelacion, V, Datos, Pasos),
          explicacion = X ].

%!  verifica_alternativas(+E, +Aspecto, +Falta, -Verificacion) is det.
%   Prueba cada alternativa de un falta/3 como hipótesis y dice qué
%   decisión resultaría. Los hechos originales no cambian.
verifica_alternativas(E, Aspecto, falta(Q, _, Alts), Ver) :-
    findall([falta=Q, cambio=Alt, veredicto_resultante=V2, veredicto_resultante_texto=VT,
             estado_visual=EV],
            ( member(Alt, Alts),
              suponiendo(Alt, once(decide(E, decision(Aspecto, V2, _, _), _))),
              etiqueta_veredicto(Aspecto, V2, VT), estado_visual(Aspecto, V2, EV) ),
            Ver).

% 5 — Hipótesis ---------------------------------------------------------------
%!  hipotesis(+Tipo, +Ticket, -Cambios) is det.
%   rechazo        todo cobro sin desenlace del ticket resulta rechazado
%   aprobacion(K)  la clave K resulta aprobada y las demás sin desenlace, rechazadas
hipotesis(rechazo, T, Cambios) :-
    ahora(A),
    claves_cobro(T, Ks),
    findall(+evento(T, rechazado(E), A),
            ( member(K, Ks), clave_sin_desenlace(T, K), ultimo_envio(T, K, E) ), Cambios).
hipotesis(aprobacion(KA), T, Cambios) :-
    ahora(A),
    claves_cobro(T, Ks),
    findall(C, ( member(K, Ks), clave_sin_desenlace(T, K), ultimo_envio(T, K, E),
                 ( K == KA -> C = +evento(T, aprobado(E), A) ; C = +evento(T, rechazado(E), A) ) ),
            Cambios).

clave_sin_desenlace(T, K) :-
    estado_clave(T, K, S, _),
    \+ memberchk(S, [aprobado, rechazado]).

ultimo_envio(T, K, E) :-
    estado_clave(T, K, _, EE),
    last(EE, E-_).

%!  que_pasaria_si(+Cambios, +Entidades, -Comparacion) is det.
que_pasaria_si(Cambios, Entidades, Comparacion) :-
    findall([entidad=E, aspecto=A, antes=V1, despues=V2, cambia=Cambia,
             aspecto_texto=AT, antes_texto=T1, despues_texto=T2, antes_visual=EV1, despues_visual=EV2,
             pasos_despues=P2, decision_despues=decision(A, V2, D2, P2)],
            ( member(E, Entidades),
              decide(E, decision(A, V1, _, _), _),
              suponiendo(Cambios, once(decide(E, decision(A, V2, D2, P2), _))),
              ( V1 == V2 -> Cambia = no ; Cambia = si ),
              etiqueta_veredicto(A, V1, T1), etiqueta_veredicto(A, V2, T2),
              humano(A, AT0), capitaliza(AT0, AT),
              estado_visual(A, V1, EV1), estado_visual(A, V2, EV2) ),
            Comparacion).

responde_(5, Params, R) :-
    pregunta(5, Texto, Tipo, Def),
    memberchk(ticket=TD, Def), param(ticket, Params, TD, T),
    es_ticket(T),
    hipotesis(rechazo, T, Cambios),
    ticket_turno(T, Tu),
    hechos_base(Antes),
    que_pasaria_si(Cambios, [T, Tu], Comp),
    hechos_base(Despues),
    ( Antes == Despues -> Intactos = si ; Intactos = no ),
    findall(F, ( member(F0, Comp), exclude(es_decision_kv, F0, F) ), Resumen),
    findall(D, ( member(F0, Comp), memberchk(decision_despues=D, F0) ), Decs),
    R = [ pregunta = Texto, tipo = Tipo,
          consulta = "hipotesis(rechazo, T, Cambios), suponiendo(Cambios, decide(E, D, X))",
          ticket = T, supuestos = Cambios,
          respuesta = Resumen,
          hechos_originales_intactos = Intactos,
          decisiones = Decs ].

es_decision_kv(decision_despues=_).

% ---------------------------------------------------------------------------
% Vistas de datos (estructura + decisiones; ninguna regla nueva)
% ---------------------------------------------------------------------------

%!  decisiones(+Entidad, -Lista) is det.   [Decision-Explicacion, ...]
decisiones(E, L) :-
    findall(D-X, decide(E, D, X), L).

veredicto_venta_de(T, V) :- once(decide(T, decision(venta, V, _, _), _)).

estado_general(E) :-
    ahora(A),
    findall(S, hecho(sucursal(S, _)), Ss),
    findall(C, hecho(caja(C, _)), Cs),
    findall(Tu, es_turno(Tu), Tus),
    findall(T, es_ticket(T), Ts),
    findall(T, ( member(T, Ts), veredicto_venta_de(T, ocurrida) ), Oc),
    findall(T, ( member(T, Ts), veredicto_venta_de(T, no_se_sabe) ), Du),
    findall(T, ( member(T, Ts), veredicto_venta_de(T, no_ocurrida) ), No),
    findall(Tu-V, ( member(Tu, Tus), once(decide(Tu, decision(corte, V, _, _), _)) ), Cortes),
    findall(Tu, member(Tu-no_se_sabe, Cortes), CPend),
    findall(Tu, member(Tu-no_cuadra, Cortes), CNo),
    findall(Tu, member(Tu-cuadra, Cortes), CSi),
    findall([entidad=En, tipo=TipoE, situacion=Si, situacion_texto=ST, gravedad=G, detalle=Det],
            ( situacion(En, Si, Ev), gravedad_situacion(Si, G), G \== correcto,
              entidad(En, TipoE), etiqueta_situacion(Si, ST),
              ( Ev = [I|_] -> texto_item(I, Det) ; Det = "" ) ),
            Alertas0),
    predsort(por_gravedad, Alertas0, Alertas),
    length(Ss, NS), length(Cs, NC), length(Tus, NTu), length(Ts, NT),
    E = [ ahora = minuto(A), en_hipotesis = no,
          conteos = [sucursales=NS, cajas=NC, turnos=NTu, tickets=NT,
                     ventas_ocurridas=Oc, ventas_dudosas=Du, ventas_no_ocurridas=No,
                     cortes_que_cuadran=CSi, cortes_pendientes=CPend, cortes_que_no_cuadran=CNo],
          alertas = Alertas ].

por_gravedad(O, A, B) :-
    memberchk(gravedad=GA, A), memberchk(gravedad=GB, B),
    rango(GA, RA), rango(GB, RB),
    compare(O0, RA-A, RB-B),
    ( O0 == (=) -> O = (<) ; O = O0 ).
rango(critico, 1). rango(desconocido, 2). rango(advertencia, 3). rango(correcto, 4).

cajas(L) :-
    findall([sucursal=S, nombre=N, zona=Z, cajas=Cs],
            ( hecho(sucursal(S, Z)), ( hecho(nombre(S, N)) -> true ; N = S ),
              findall([caja=C, turno_actual=TA, turnos=Tus],
                      ( hecho(caja(C, S)),
                        ( turno_actual(C, TA) -> true ; TA = ninguno ),
                        findall(TuD, ( hecho(turno(Tu, C, _, _, _)), resumen_turno(Tu, TuD) ), Tus) ),
                      Cs) ),
            L).

resumen_turno(Tu, [turno=Tu, caja=C, cajero=P, apertura=minuto(A), cierre=Ci2, corte=V,
                   corte_texto=VT, estado_visual=EV, tickets=Ts]) :-
    hecho(turno(Tu, C, P, A, Ci)),
    ( Ci == abierto -> Ci2 = abierto ; Ci2 = minuto(Ci) ),
    once(decide(Tu, decision(corte, V, _, _), _)),
    estado_visual(corte, V, EV),
    etiqueta_veredicto(corte, V, VT),
    tickets_de_turno(Tu, Ts).

lista_turnos(L) :-
    findall(D, ( es_turno(Tu), resumen_turno(Tu, D) ), L).

resumen_ticket(T, [ticket=T, turno=Tu, caja=C, sucursal=S, sucursal_nombre=SN, zona=Z, cajero=P,
                   abierto_en=Ab, venta=V, venta_texto=VT, estado_proceso=EP, estado_visual=EV,
                   total_registrado=Tot, situaciones=Sits]) :-
    ticket_turno(T, Tu), ticket_caja(T, C), ticket_sucursal(T, S), ticket_zona(T, Z),
    ticket_cajero(T, P),
    ( apertura(T, A) -> Ab = minuto(A) ; Ab = desconocido ),
    veredicto_venta_de(T, V), estado_proceso(T, EP),
    estado_visual(venta, V, EV), etiqueta_veredicto(venta, V, VT),
    ( hecho(nombre(S, SN)) -> true ; SN = S ),
    ( hecho(total_registrado(T, X)) -> Tot = dinero(mxn, X) ; Tot = desconocido ),
    findall([situacion=Si, situacion_texto=ST, gravedad=G],
            ( situacion(T, Si, _), gravedad_situacion(Si, G), etiqueta_situacion(Si, ST) ), Sits).

lista_tickets(L) :-
    findall(D, ( es_ticket(T), resumen_ticket(T, D) ), L).

%!  ficha_ticket(+T, -Ficha) is semidet.
%   Ficha: Clave=Valor; incluye decisiones=[Decision-Explicacion].
ficha_ticket(T, F) :-
    es_ticket(T),
    resumen_ticket(T, R),
    reglas:analisis_descuentos(T, descuentos(PDesc, _, _, _)),
    findall([producto=P, nombre=N, cantidad=Q, precio=Pr, importe=Im, descuento=De, base=Ba],
            ( member(PD, PDesc), memberchk(producto=P, PD), memberchk(cantidad=Q, PD),
              memberchk(precio=Pr, PD), memberchk(importe=Im, PD), memberchk(descuento=De, PD),
              memberchk(base=Ba, PD), ( hecho(producto(P, N)) -> true ; N = P ) ), Partidas),
    findall([forma=Fo, monto=dinero(Mo, X)], hecho(pago(T, Fo, Mo, X)), Pagos),
    findall([moneda=Mo, monto=dinero(Mo, X)], hecho(vuelto(T, Mo, X)), Vuelto),
    claves_cobro(T, Ks),
    findall([clave=K, estado=S, envios=Es, clave_del_ticket=Mismo, lectura=Lect],
            ( member(K, Ks), estado_clave(T, K, S, EE),
              findall([envio=E, estado=SE], member(E-SE, EE), Es),
              ( hecho(ticket(T, _, K)) -> Mismo = si ; Mismo = no ),
              length(EE, NE), lectura_clave(Mismo, NE, Lect) ), Intentos),
    estado_timbrado(T, Timb),
    eventos_ticket(T, Evs),
    decisiones(T, Decs),
    findall([situacion=Si, gravedad=G, evidencia=Ev],
            ( situacion(T, Si, Ev), gravedad_situacion(Si, G) ), Sits),
    findall(I, ( faltante(T, _, I) ), Falt0), list_to_set(Falt0, Faltantes),
    append(R, [ partidas = Partidas, pagos = Pagos, vuelto = Vuelto,
                intentos_de_cobro = Intentos, timbrado = Timb,
                eventos = Evs, decisiones = Decs, situaciones_detalle = Sits,
                faltantes = Faltantes ], F).

%   Lectura de un cobro lógico (misma clave = mismo cobro; clave nueva = cobro distinto).
lectura_clave(no, _, "Cobro distinto del original: clave nueva (podría cobrarse aparte)") :- !.
lectura_clave(si, N, S) :- N > 1, !,
    format(string(S), "Un solo cobro repetido: ~d envíos con la misma clave", [N]).
lectura_clave(si, _, "Un solo envío con la clave del ticket").

ficha_turno(Tu, F) :-
    es_turno(Tu),
    resumen_turno(Tu, R),
    memberchk(tickets=Ts, R),
    findall(D, ( member(T, Ts), resumen_ticket(T, D) ), Tickets),
    decisiones(Tu, Decs),
    findall([situacion=Si, gravedad=G, evidencia=Ev],
            ( situacion(Tu, Si, Ev), gravedad_situacion(Si, G) ), Sits),
    findall(Mo-[min=dinero(Mo, Mi), max=dinero(Mo, Ma)],
            ( member(Mo, [mxn, usd]), conteo_que_cuadraria(Tu, Mo, Mi, Ma) ), Rangos),
    findall(Mo=V, member(Mo-V, Rangos), RangosKV),
    desenlaces_verificados(Tu, Des),
    append(R, [ detalle_tickets = Tickets, decisiones = Decs, situaciones_detalle = Sits,
                conteo_que_cuadraria = RangosKV, desenlaces_verificados = Des ], F).

%!  desenlaces_verificados(+Turno, -Lista) is det.
%   Para cada venta en proceso del turno, cada desenlace posible del cobro
%   se evalúa como hipótesis y se dice qué decidiría el gemelo sobre el corte.
desenlaces_verificados(Tu, L) :-
    tickets_de_turno(Tu, Ts),
    findall([ticket=T, supuesto=Sup, supuesto_texto=SupT, cambios=C, corte=V, corte_texto=VT,
             estado_visual=EV, venta=VV, venta_texto=VVT, pasos=Pasos],
            ( member(T, Ts), en_proceso(T),
              desenlace_posible(T, Sup, C), C \== [],
              suponiendo(C, ( once(decide(Tu, decision(corte, V, _, Pasos), _)),
                              once(decide(T, decision(venta, VV, _, _), _)) )),
              etiqueta_veredicto(corte, V, VT), estado_visual(corte, V, EV),
              etiqueta_veredicto(venta, VV, VVT),
              texto_desenlace(T, Sup, SupT) ),
            L).

desenlace_posible(T, aprobacion(K), C) :-
    claves_cobro(T, Ks), member(K, Ks), clave_sin_desenlace(T, K),
    hipotesis(aprobacion(K), T, C).
desenlace_posible(T, rechazo, C) :-
    hipotesis(rechazo, T, C).

texto_desenlace(T, aprobacion(K), S) :- format(string(S), "Si el banco aprueba la clave ~w de ~w (y rechaza las demás)", [K, T]).
texto_desenlace(T, rechazo, S) :- format(string(S), "Si el banco rechaza todos los cobros de ~w", [T]).

%!  verifica_falta(+Entidad, +Aspecto, +NFalta, +NAlternativa, -R) is semidet.
%   «Probar como hipótesis»: toma la alternativa NAlternativa del elemento
%   falta/3 número NFalta (contados desde 0) de la explicación y evalúa qué
%   cambiaría. La alternativa sale de las reglas, no de la petición.
verifica_falta(E, Aspecto, NF, NA, R) :-
    once(decide(E, decision(Aspecto, _, _, _), X)),
    findall(F, ( member(F, X), F = falta(_, _, _) ), Faltas),
    nth0(NF, Faltas, falta(Q, Quien, Alts)),
    nth0(NA, Alts, Cambios),
    (   entidad(E, ticket) -> ticket_turno(E, Tu), Ents = [E, Tu] ; Ents = [E] ),
    hechos_base(Antes),
    que_pasaria_si(Cambios, Ents, Comp),
    hechos_base(Despues),
    ( Antes == Despues -> Intactos = si ; Intactos = no ),
    findall(F0, ( member(C0, Comp), exclude(es_decision_kv, C0, F0) ), Resumen),
    findall(D, ( member(C0, Comp), memberchk(decision_despues=D, C0) ), Decs),
    humano(Q, QS), humano(Quien, WS), humano(Cambios, CS),
    format(string(Txt), "Supuesto: ~w (falta: ~w; quién puede darlo: ~w).", [CS, QS, WS]),
    R = [entidad=E, aspecto=Aspecto, supuesto_texto=Txt, supuestos=Cambios,
         respuesta=Resumen, hechos_originales_intactos=Intactos, decisiones=Decs].

%!  lista_situaciones(?Entidad, ?Situacion, -Lista) is det.
lista_situaciones(E, S, L) :-
    findall([entidad=E, situacion=S, descripcion=De, gravedad=G, evidencia=Ev],
            ( situacion(E, S, Ev), situacion_tipo(S, _, De), gravedad_situacion(S, G) ),
            L).

supuestos(L) :-
    findall([nombre=N, valor=V, unidad=U, origen=O, descripcion=D],
            parametro_info(N, V, U, O, D), P),
    findall([rol=R, tope_porcentaje=T], tope_rol(R, T), Topes),
    findall([tipo=Ti, prioridad=Pr], prioridad_tipo(Ti, Pr), Prios),
    findall([id=I, origen=O, texto=Tx], supuesto_regla(I, O, Tx), Reglas),
    ( confirmacion_supuestos(Q, F) -> Conf = [confirmados_por=Q, fecha=F] ; Conf = no ),
    L = [confirmacion = Conf, parametros = P, topes_por_rol = Topes, desempate = Prios, reglas = Reglas].

% ---------------------------------------------------------------------------
% Impresión legible en la consola
% ---------------------------------------------------------------------------

%!  explica(+Entidad) is det.
%!  explica(+Entidad, +Aspecto) is det.
%   Imprime cada decisión con su explicación redactada, agrupada por clase.
explica(E) :- explica(E, _).
explica(E, Aspecto) :-
    forall(decide(E, decision(Aspecto, V, _, Pasos), X),
           ( humano(V, VS),
             format("~n== ~w · ~w: ~w~n", [E, Aspecto, VS]),
             forall(member(P, Pasos), ( humano(P, PS), format("   paso: ~w~n", [PS]) )),
             forall(member(C, [sabido, regla, condicion, inferido, desconocido, falta, riesgo]),
                    forall(( member(I, X), clase_item(I, C) ),
                           ( texto_item(I, T), format("   [~w] ~w~n", [C, T]) ))) )).
