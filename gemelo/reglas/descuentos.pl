/*  reglas/descuentos.pl — Situación 4: promociones, cupones, cortesías y topes.

    Elegibilidad, límite y desempate se declaran una sola vez y valen para
    todas las partidas:
      1. Candidatos «de precio» (promociones del producto y cupones
         presentados). Cada uno se evalúa en tres valores contra sus
         condiciones.
      2. Los del mismo grupo excluyente compiten: gana el de mayor beneficio
         para el cliente; si empatan, el de menor prioridad_tipo/2; si
         persiste, el de menor identificador.
      3. Las cortesías capturadas se aplican sobre lo que queda, si quien las
         captura tiene tope suficiente o hay una autorización vigente.
      4. El IVA se calcula sobre la base resultante (reglas/impuestos.pl).
*/

%!  analisis_descuentos(+T, -R) is det.
%   R = descuentos(Partidas, Aplicados, Descartados, Valor3)
analisis_descuentos(T, descuentos(Partidas, Aplicados, Descartados, V)) :-
    findall(P-Q-Pr, hecho(partida(T, P, Q, Pr)), Ps),
    foldl(evalua_partida(T), Ps, r([], [], [], si), r(Partidas, Aplicados, Descartados0, V)),
    findall(D, cupon_sin_partida(T, D), Huerfanos),
    append(Descartados0, Huerfanos, Descartados).

evalua_partida(T, P-Q-Pr, r(Pa0, Ap0, De0, V0), r(Pa, Ap, De, V)) :-
    Importe is Q * Pr,
    findall(c(Id, Tipo, Vc, Razones, Monto, Pct),
            ( candidato_precio(T, P, Id, Tipo),
              elegibilidad(T, P, Q, Id, Vc, Razones),
              hecho(beneficio(Id, porcentaje(Pct))),
              porcentaje_de(Importe, Pct, Monto) ),
            Cands),
    resuelve_precio(P, Importe, Cands, ApP, DeP, MontoPrecio, Vp),
    Resto is Importe - MontoPrecio,
    findall(cc(Pct, Persona, Min), hecho(cortesia_capturada(T, P, Pct, Persona, Min)), Corts),
    foldl(aplica_cortesia(T, P), Corts, Resto-[]-[], Base-ApCRev-DeCRev),
    reverse(ApCRev, ApC),
    reverse(DeCRev, DeC),
    Descuento is Importe - Base,
    Part = [producto=P, cantidad=Q, precio=dinero(mxn, Pr), importe=dinero(mxn, Importe),
            descuento=dinero(mxn, Descuento), base=dinero(mxn, Base)],
    append(Pa0, [Part], Pa),
    append([Ap0, ApP, ApC], Ap),
    append([De0, DeP, DeC], De),
    y3(V0, Vp, V).

%!  candidato_precio(+T, +P, -Id, -Tipo) is nondet.
%   Promociones de temporada del producto (las aplica el sistema) y cupones
%   presentados (reservados) en el ticket para ese producto.
candidato_precio(_, P, Id, promocion) :-
    hecho(promocion(Id, P, promocion)).
candidato_precio(T, P, Id, cupon) :-
    hecho(reserva_cupon(Id, T, _, _)),
    hecho(promocion(Id, P, cupon)).

cupon_sin_partida(T, [partida=ninguna, promocion=Id, tipo=cupon,
                      razon=no_hay_partida_del_producto(P), estado=no,
                      que_falta=comprar_el_producto(P), quien_puede=cliente]) :-
    hecho(reserva_cupon(Id, T, _, _)),
    hecho(promocion(Id, P, cupon)),
    \+ hecho(partida(T, P, _, _)).

%!  elegibilidad(+T, +P, +Q, +Id, -V, -Razones) is det.
%   V en tres valores; Razones: condiciones que no se cumplen o no se saben.
elegibilidad(T, P, Q, Id, V, Razones) :-
    findall(C-Vc-Det, ( hecho(condicion(Id, C)), evalua_condicion(C, T, P, Q, Id, Vc, Det) ), Cs),
    findall(Vc, member(_-Vc-_, Cs), Vs),
    todos3(Vs, V),
    findall(cond(C, Vc, Det), ( member(C-Vc-Det, Cs), Vc \== si ), Razones).

evalua_condicion(cantidad_minima(N), _, _, Q, _, V, tiene(Q)) :-
    ( Q >= N -> V = si ; V = no ).
evalua_condicion(vigente(D, H), T, _, _, _, V, abierto_en(A)) :-
    apertura(T, A),
    ( D =< A, A =< H -> V = si ; V = no ).
evalua_condicion(requiere_producto(P2), T, _, _, _, V, requiere(P2)) :-
    ( hecho(partida(T, P2, _, _)) -> V = si ; V = no ).
evalua_condicion(uso_unico, T, _, _, Id, V, Det) :-
    disponibilidad_cupon(Id, T, V, Det).

%!  disponibilidad_cupon(+Cupon, +T, -V, -Detalle) is det.
%   Un cupón de un solo uso está disponible para T si ninguna reserva
%   anterior (menor secuencia) lo consumió. Una reserva anterior cuya venta
%   sigue sin desenlace lo deja en «no se sabe».
disponibilidad_cupon(Cupon, T, V, Det) :-
    once(hecho(reserva_cupon(Cupon, T, Seq, _))),
    findall(S0-T0, ( hecho(reserva_cupon(Cupon, T0, S0, _)), S0 < Seq ), Prev0),
    keysort(Prev0, Prev),
    findall(T0-C3, ( member(_-T0, Prev), consumo_cupon(Cupon, T0, C3) ), Consumos),
    (   member(T0-si, Consumos)          -> V = no, Det = usado_por(T0)
    ;   member(T0-no_se_sabe, Consumos)  -> V = no_se_sabe, Det = reservado_por(T0)
    ;   V = si, Det = libre
    ).

%!  consumo_cupon(+Cupon, +T0, -V) is det.
%   ¿T0 consumió el cupón? Solo si lo aplicó (ganó el desempate) y su venta
%   ocurrió. Si la venta de T0 sigue en duda, no se sabe.
consumo_cupon(Cupon, T0, V) :-
    analisis_descuentos(T0, descuentos(_, Ap, _, _)),
    (   member(A, Ap), memberchk(promocion=Cupon, A)
    ->  venta_ocurrida(T0, V, _)
    ;   V = no
    ).

%!  resuelve_precio(+P, +Importe, +Candidatos, -Aplicados, -Descartados, -Monto, -V)
resuelve_precio(P, Importe, Cands, Aplicados, Descartados, Monto, V) :-
    include(cand_valor(si), Cands, Eleg),
    include(cand_valor(no_se_sabe), Cands, Inciertos),
    include(cand_valor(no), Cands, NoEleg),
    (   Eleg == []
    ->  Aplicados = [], Monto = 0, Ganador = ninguno, MontoG = 0
    ;   map_list_to_pairs(clave_desempate, Eleg, Pares),
        keysort(Pares, [_-G|_]),
        G = c(GId, GTipo, _, _, MontoG, GPct),
        Ganador = GId, Monto = MontoG,
        Aplicados = [[partida=P, promocion=GId, tipo=GTipo, porcentaje=GPct,
                      sobre=dinero(mxn, Importe), monto=dinero(mxn, MontoG),
                      autoridad=regla_de_la_promocion]]
    ),
    findall(D, ( member(c(Id, Tipo, _, _, M, _), Eleg), Id \== Ganador,
                 D = [partida=P, promocion=Id, tipo=Tipo,
                      razon=incompatible_con(Ganador, dinero(mxn, M), dinero(mxn, MontoG)),
                      estado=no, que_falta=nada_lo_cambia_gana_el_de_mayor_beneficio,
                      quien_puede=nadie] ),
            DIncomp),
    findall(D, ( member(c(Id, Tipo, _, Razones, _, _), NoEleg),
                 que_falta_razones(Razones, Falta, Quien),
                 D = [partida=P, promocion=Id, tipo=Tipo, razon=no_elegible(Razones),
                      estado=no, que_falta=Falta, quien_puede=Quien] ),
            DNo),
    findall(D, ( member(c(Id, Tipo, _, Razones, _, _), Inciertos),
                 D = [partida=P, promocion=Id, tipo=Tipo, razon=no_se_sabe(Razones),
                      estado=no_se_sabe, que_falta=desenlace_de_la_venta_que_lo_reservo,
                      quien_puede=banco_adquirente] ),
            DInc),
    append([DIncomp, DNo, DInc], Descartados),
    %  Un candidato incierto solo vuelve dudoso el resultado si podría ganar.
    (   member(c(_, _, _, _, MI, _), Inciertos), MI > MontoG -> V = no_se_sabe ; V = si ).

cand_valor(V, c(_, _, V, _, _, _)).

clave_desempate(c(Id, Tipo, _, _, Monto, _), k(NegMonto, Prio, Id)) :-
    NegMonto is -Monto,
    ( prioridad_tipo(Tipo, Prio) -> true ; Prio = 99 ).

que_falta_razones(Razones, Falta, Quien) :-
    (   member(cond(uso_unico, no, usado_por(T0)), Razones)
    ->  Falta = ninguno_el_cupon_ya_se_uso_en(T0), Quien = nadie
    ;   member(cond(cantidad_minima(N), no, _), Razones)
    ->  Falta = llevar_al_menos(N), Quien = cliente
    ;   member(cond(vigente(_, _), no, _), Razones)
    ->  Falta = ninguno_fuera_de_vigencia, Quien = nadie
    ;   member(cond(requiere_producto(P2), no, _), Razones)
    ->  Falta = agregar_el_producto(P2), Quien = cliente
    ;   Falta = cumplir_condiciones(Razones), Quien = cliente
    ).

% ---------------------------------------------------------------------------
% Cortesías y topes por rol
% ---------------------------------------------------------------------------

aplica_cortesia(T, P, cc(Pct, Persona, Min), Resto0-Ap0-De0, Resto-Ap-De) :-
    evalua_cortesia(T, P, Pct, Persona, Min, Res),
    (   Res = aplicada(Autoridad)
    ->  porcentaje_de(Resto0, Pct, Monto),
        Resto is Resto0 - Monto,
        Ap = [[partida=P, promocion=cortesia, tipo=cortesia, porcentaje=Pct,
               sobre=dinero(mxn, Resto0), monto=dinero(mxn, Monto),
               capturo=Persona, autoridad=Autoridad]|Ap0],
        De = De0
    ;   Res = descartada(Razon, Falta, Quienes, Sospechosa),
        Resto = Resto0, Ap = Ap0,
        De = [[partida=P, promocion=cortesia, tipo=cortesia, porcentaje=Pct,
               capturo=Persona, razon=Razon, estado=no, que_falta=Falta,
               quien_puede=Quienes, sospechosa=Sospechosa]|De0]
    ).

%!  evalua_cortesia(+T, +P, +Pct, +Persona, +MinCaptura, -Resultado) is det.
evalua_cortesia(T, P, Pct, Persona, Min, Res) :-
    (   hecho(rol(Persona, Rol)), tope_rol(Rol, Tope) -> true ; Rol = desconocido, Tope = 0 ),
    aggregate_all(max(X), tope_rol(_, X), MaxTope),
    (   Pct =< Tope
    ->  Res = aplicada(propia(Rol, tope(Tope)))
    ;   Pct > MaxTope
    ->  Res = descartada(excede_todo_tope(Pct, MaxTope), ninguno_ningun_rol_puede_autorizarlo,
                         [], si)
    ;   autorizacion_vigente(descuento(T, P), T, Pct, Min, G, MA)
    ->  Res = aplicada(autorizada_por(G, MA))
    ;   quienes_pueden_autorizar(T, Pct, Persona, Quienes),
        findall(A, autorizacion_no_valida(descuento(T, P), T, Pct, Min, A), Invalidas),
        Res = descartada(excede_tope_del_rol(Rol, Tope, Pct, autorizaciones_no_validas(Invalidas)),
                         autorizacion_de_gerente, Quienes, no)
    ).

%!  autorizacion_vigente(+Objeto, +T, +Pct, +Desde, -Gerente, -Minuto) is semidet.
%   Pct = ninguno para objetos sin porcentaje (cancelaciones).
autorizacion_vigente(Objeto, T, Pct, Desde, G, MA) :-
    hecho(autorizacion(G, Objeto, MA)),
    autorizacion_valida(G, T, Pct, Desde, MA, []),
    !.

autorizacion_no_valida(Objeto, T, Pct, Desde, autorizacion(G, MA, Motivos)) :-
    hecho(autorizacion(G, Objeto, MA)),
    autorizacion_valida(G, T, Pct, Desde, MA, Motivos),
    Motivos \== [].

autorizacion_valida(G, T, Pct, Desde, MA, Motivos) :-
    ticket_sucursal(T, S),
    parametro(vigencia_autorizacion_min, Vig),
    findall(M, motivo_invalida(G, S, Pct, Desde, MA, Vig, M), Motivos).

motivo_invalida(G, _, _, _, _, _, no_es_gerente(G)) :-
    \+ hecho(rol(G, gerente)).
motivo_invalida(G, S, _, _, _, _, no_pertenece_a_la_sucursal(S)) :-
    \+ hecho(adscripcion(G, S)).
motivo_invalida(G, _, Pct, _, _, _, tope_insuficiente(Tope)) :-
    integer(Pct),
    hecho(rol(G, Rol)), tope_rol(Rol, Tope), Pct > Tope.
motivo_invalida(_, _, _, Desde, MA, _, anterior_a_la_solicitud) :-
    MA < Desde.
motivo_invalida(_, _, _, Desde, MA, Vig, vencida(Vig)) :-
    MA - Desde > Vig.

quienes_pueden_autorizar(T, Pct, Excepto, Quienes) :-
    ticket_sucursal(T, S),
    findall(G, ( hecho(rol(G, Rol)), Rol == gerente, G \== Excepto,
                 hecho(adscripcion(G, S)),
                 ( integer(Pct) -> tope_rol(Rol, Tope), Pct =< Tope ; true ) ),
            Qs),
    sort(Qs, Quienes).

%!  bases_ticket(+T, -Bases) is det.   [Producto-BaseCentavos, ...]
bases_ticket(T, Bases) :-
    analisis_descuentos(T, descuentos(Partidas, _, _, _)),
    findall(P-B, ( member(Pa, Partidas), memberchk(producto=P, Pa),
                   memberchk(base=dinero(_, B), Pa) ), Bases).

tiene_descuentos_que_evaluar(T) :-
    hecho(partida(T, P, _, _)),
    (   hecho(promocion(_, P, promocion))
    ;   hecho(reserva_cupon(_, T, _, _))
    ;   hecho(cortesia_capturada(T, P, _, _, _))
    ),
    !.

% ---------------------------------------------------------------------------
% Decisión: aspecto «descuentos»
% ---------------------------------------------------------------------------

decide_descuentos(T, decision(descuentos, Ver, Datos, Pasos), Expl) :-
    analisis_descuentos(T, descuentos(Partidas, Aplicados, Descartados, V)),
    ( V == si -> Ver = determinados ; Ver = no_se_sabe ),
    findall(B, ( member(Pa, Partidas), memberchk(base=dinero(_, B), Pa) ), Bs),
    sum_list(Bs, BaseTotal),
    Datos = [ aplicados = Aplicados,
              descartados = Descartados,
              partidas = Partidas,
              base_gravable = dinero(mxn, BaseTotal),
              orden_de_aplicacion = [promocion_o_cupon, cortesia, iva_sobre_la_base] ],
    findall(Paso, paso_descartado(T, Descartados, Paso), Pasos0),
    list_to_set(Pasos0, Pasos),
    explicacion_descuentos(T, Aplicados, Descartados, Expl).

paso_descartado(_, Des, obtener_autorizacion(promocion=Id, partida=P, de=Quien)) :-
    member(D, Des), memberchk(que_falta=autorizacion_de_gerente, D),
    memberchk(promocion=Id, D), memberchk(partida=P, D), memberchk(quien_puede=Quien, D).
paso_descartado(_, Des, revisar_captura_posible_error_o_abuso(partida=P, capturo=X)) :-
    member(D, Des), memberchk(sospechosa=si, D),
    memberchk(partida=P, D), memberchk(capturo=X, D).
paso_descartado(_, Des, esperar_desenlace_de_la_reserva(promocion=Id)) :-
    member(D, Des), memberchk(estado=no_se_sabe, D), memberchk(promocion=Id, D).

explicacion_descuentos(T, Aplicados, Descartados, Expl) :-
    findall(sabido(H), ( H = partida(T, _, _, _), hecho(H) ), S1),
    findall(sabido(H), ( H = reserva_cupon(_, T, _, _), hecho(H) ), S2),
    findall(sabido(H), ( H = cortesia_capturada(T, _, _, _, _), hecho(H) ), S3),
    findall(sabido(H), ( H = autorizacion(_, descuento(T, _), _), hecho(H) ), S4),
    findall(sabido(H), ( hecho(partida(T, P, _, _)), H = promocion(_, P, promocion), hecho(H) ), S5),
    findall(sabido(H), ( H = reserva_cupon(C, T0, _, _), hecho(reserva_cupon(C, T, _, _)),
                         T0 \== T, hecho(H) ), S6),
    Reglas = [regla(elegibilidad_de_descuentos), regla(desempate_de_descuentos),
              regla(tope_por_rol), regla(orden_descuentos)],
    findall(inferido(aplicado(Id, P, M), elegibilidad_de_descuentos, []),
            ( member(A, Aplicados), memberchk(promocion=Id, A), memberchk(partida=P, A),
              memberchk(monto=M, A) ), I1),
    findall(inferido(descartado(Id, P, Razon), Regla, []),
            ( member(D, Descartados), memberchk(promocion=Id, D), memberchk(partida=P, D),
              memberchk(razon=Razon, D), regla_de_razon(Razon, Regla) ), I2),
    findall(desconocido(disponibilidad_del_cupon(Id), [desenlace_de_la_venta_que_lo_reservo]),
            ( member(D, Descartados), memberchk(estado=no_se_sabe, D), memberchk(promocion=Id, D) ), I3),
    findall(falta(autorizacion_de_descuento(T, P), Quien,
                  Alts),
            ( member(D, Descartados), memberchk(que_falta=autorizacion_de_gerente, D),
              memberchk(partida=P, D), memberchk(quien_puede=Quien, D),
              ahora(A0),
              findall([+autorizacion(G, descuento(T, P), A0)], member(G, Quien), Alts) ),
            I4),
    findall(I, riesgo_descartado(Descartados, I), I5),
    append([S1, S2, S3, S4, S5, S6, Reglas, I1, I2, I3, I4, I5], Expl).

regla_de_razon(incompatible_con(_, _, _), desempate_de_descuentos) :- !.
regla_de_razon(excede_tope_del_rol(_, _, _, _), tope_por_rol) :- !.
regla_de_razon(excede_todo_tope(_, _), tope_por_rol) :- !.
regla_de_razon(no_elegible(Rs), cupon_un_solo_uso) :- memberchk(cond(uso_unico, _, _), Rs), !.
regla_de_razon(_, elegibilidad_de_descuentos).

riesgo_descartado(Des, riesgo(descartar_sin_razon(Id), cliente, esperaba_el_descuento)) :-
    member(D, Des), memberchk(promocion=Id, D), memberchk(estado=no, D).
riesgo_descartado(Des, riesgo(aplicarlo_sin_autoridad(Id, P), tienda, pierde_margen)) :-
    member(D, Des), memberchk(promocion=Id, D), memberchk(partida=P, D),
    memberchk(que_falta=autorizacion_de_gerente, D).
riesgo_descartado(Des, riesgo(aplicar_dos_veces_el_cupon(Id), tienda, regala_dos_descuentos_de_un_solo_uso)) :-
    member(D, Des), memberchk(promocion=Id, D), memberchk(tipo=cupon, D).
