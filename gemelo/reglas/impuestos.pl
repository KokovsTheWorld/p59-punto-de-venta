/*  reglas/impuestos.pl — Situación 3: ¿qué tasa lleva la partida?

    La tasa no es un dato de la partida. Se deduce de:
      - la zona de la sucursal (sabido),
      - el instante en que la venta OCURRE (inferido en reglas/venta.pl),
      - la vigencia del estímulo y qué tan reciente es su confirmación.

    Resultado de la tasa:
      cierta(T)        todas las premisas están confirmadas
      inferida(T)      el periodo registrado la cubre, pero la confirmación
                       es más vieja que el máximo aceptado
      dudosa(Cands)    no se sabe: vigencia sin confirmar o sin registro
      no_aplica        la venta no ocurrió

    Redondeo: IVA por partida = round(base × tasa / 100), mitad hacia arriba.
      por_partida  Σ (base + IVA redondeado de cada partida)
      por_total    Σ base + round(Σ base × tasa / 100)
*/

%!  instante_para_tasa(+T, -Estado, -Minuto) is det.
%   Estado: conocido | provisional (aún no ocurre: será en o después de
%   «ahora») | no_aplica.
instante_para_tasa(T, Estado, M) :-
    venta_ocurrida(T, V, Min),
    (   V == si         -> Estado = conocido, M = Min
    ;   V == no_se_sabe -> Estado = provisional, ahora(M)
    ;   Estado = no_aplica, M = ninguno
    ).

%!  tasa_en(+Zona, +Minuto, -Resultado, -Fundamento) is det.
tasa_en(interior, _, cierta(G), [zona_interior_tasa_general]) :-
    !,
    parametro(tasa_iva_general, G).
tasa_en(frontera, M, R, F) :-
    parametro(tasa_iva_general, G),
    parametro(antiguedad_max_confirmacion_min, Max),
    (   hecho(estimulo_sin_vigencia(D, H, C)), integer(C), D =< M, M =< H
    ->  R = cierta(G), F = [estimulo_sin_vigencia(D, H, C)]
    ;   hecho(estimulo(Ta, D, H, C)), integer(C), D =< M, M =< H, M - C =< Max
    ->  R = cierta(Ta), F = [estimulo(Ta, D, H, C), confirmacion_reciente(C)]
    ;   hecho(estimulo(Ta, D, H, C)), integer(C), D =< M, M =< H
    ->  R = inferida(Ta), F = [estimulo(Ta, D, H, C), confirmacion_antigua(C, Max)]
    ;   hecho(estimulo(Ta, D, H, sin_confirmar)), D =< M, M =< H
    ->  sort([Ta, G], Cands), R = dudosa(Cands), F = [estimulo(Ta, D, H, sin_confirmar)]
    ;   findall(X, hecho(estimulo(X, _, _, _)), Xs), sort([G|Xs], Cands),
        R = dudosa(Cands), F = [sin_vigencia_registrada_para(M)]
    ).

%!  tasa_ticket(+T, -Resultado, -Info) is det.
%   Info = [zona=Z, instante=Estado-Minuto, fundamento=F]
tasa_ticket(T, R, [zona=Z, instante=Est-M, fundamento=F]) :-
    ticket_zona(T, Z),
    instante_para_tasa(T, Est, M),
    (   Est == no_aplica
    ->  R = no_aplica, F = [la_venta_no_ocurrio]
    ;   tasa_en(Z, M, R, F)
    ).

tasas_candidatas(cierta(X), [X]).
tasas_candidatas(inferida(X), [X]).
tasas_candidatas(dudosa(Xs), Xs).

%!  desglose(+T, +Tasa, -Desglose) is det.
desglose(T, Tasa, [tasa=Tasa, partidas=Ps, total_por_partida=dinero(mxn, TP),
                   total_por_total=dinero(mxn, TT), diferencia_centavos=Dif,
                   residuos_centesimas=Residuos]) :-
    bases_ticket(T, Bases),
    findall([producto=P, base=dinero(mxn, B), iva_exacto_centesimas=Ex,
             iva=dinero(mxn, Iva), residuo_centesimas=Res],
            ( member(P-B, Bases),
              Ex is B * Tasa,
              Iva is (Ex + 50) // 100,
              Res is Iva * 100 - Ex ),
            Ps),
    findall(B, member(_-B, Bases), Bs),
    sum_list(Bs, SB),
    findall(I, ( member(Pa, Ps), memberchk(iva=dinero(_, I), Pa) ), Is),
    sum_list(Is, SI),
    TP is SB + SI,
    SumEx is SB * Tasa,
    IvaTotal is (SumEx + 50) // 100,
    TT is SB + IvaTotal,
    Dif is TP - TT,
    findall(R, ( member(Pa, Ps), memberchk(residuo_centesimas=R, Pa) ), Residuos).

%!  total_oficial(+T, -Tasa, -Total) is semidet.
%   Total por el método oficial cuando la tasa es cierta o inferida.
total_oficial(T, Tasa, Total) :-
    tasa_ticket(T, R, _),
    tasas_candidatas(R, [Tasa]),
    desglose(T, Tasa, D),
    parametro(metodo_redondeo_oficial, Met),
    metodo_total(Met, D, Total).

metodo_total(por_partida, D, Total) :- memberchk(total_por_partida=dinero(_, Total), D).
metodo_total(por_total, D, Total)   :- memberchk(total_por_total=dinero(_, Total), D).

%!  total_cobrado(+T, -Total) is semidet.
%   Lo que la caja cobró (total impreso). Hecho del sistema que se audita.
total_cobrado(T, Total) :-
    hecho(total_registrado(T, Total)).

% ---------------------------------------------------------------------------
% Decisión: aspecto «tasa»
% ---------------------------------------------------------------------------

decide_tasa(T, decision(tasa, Ver, Datos, Pasos), Expl) :-
    tasa_ticket(T, R, Info),
    memberchk(zona=Z, Info), memberchk(instante=Est-M, Info), memberchk(fundamento=F, Info),
    (   R == no_aplica
    ->  Ver = no_aplica, Datos = [zona=Z, motivo=la_venta_no_ocurrio], Pasos = [],
        Expl = [regla(tasa_por_instante), inferido(sin_tasa_porque_no_hay_venta(T), tasa_por_instante, [])]
    ;   functor(R, Ver, 1),
        tasas_candidatas(R, Cands),
        parametro(metodo_redondeo_oficial, Met),
        findall(D, ( member(Ta, Cands), desglose(T, Ta, D) ), Desgloses),
        apertura(T, A),
        tasa_en(Z, A, RA, _),
        (   RA == R -> Cruza = no ; Cruza = si(tasa_al_abrir(RA)) ),
        (   total_cobrado(T, Cob) -> Cobrado = dinero(mxn, Cob) ; Cobrado = desconocido ),
        coincidencia(Desgloses, Met, Cobrado, Coincide),
        ( Est == conocido -> Inst = minuto(M) ; Inst = provisional(minuto(M)) ),
        Datos = [ zona = Z,
                  instante_de_la_venta = Inst,
                  abierto_en = minuto(A),
                  cruza_cambio_de_vigencia = Cruza,
                  tasa = R,
                  metodo_oficial = Met,
                  desgloses = Desgloses,
                  total_cobrado = Cobrado,
                  cobrado_corresponde_a_la_tasa = Coincide ],
        pasos_tasa(Ver, Pasos),
        explicacion_tasa(T, Z, Est, M, A, R, RA, F, Desgloses, Met, Cobrado, Expl)
    ).

coincidencia(Desgloses, Met, dinero(_, Cob), Coincide) :-
    !,
    findall(Ta, ( member(D, Desgloses), memberchk(tasa=Ta, D), metodo_total(Met, D, Cob) ), Ts),
    ( Ts == [] -> Coincide = ninguna ; Coincide = Ts ).
coincidencia(_, _, _, desconocido).

pasos_tasa(cierta, []).
pasos_tasa(inferida, [reconfirmar_la_vigencia_del_estimulo]).
pasos_tasa(dudosa, [confirmar_la_vigencia_del_estimulo_en_fuente_oficial,
                    definir_la_tasa_con_contabilidad_antes_de_timbrar]).

explicacion_tasa(T, Z, Est, M, A, R, RA, F, Desgloses, Met, Cobrado, Expl) :-
    ticket_sucursal(T, S),
    findall(sabido(H), ( H = sucursal(S, _), hecho(H) ), S1),
    findall(sabido(H), ( H = partida(T, _, _, _), hecho(H) ), S2),
    findall(sabido(H), ( H = estimulo(_, _, _, _), hecho(H) ), S3),
    findall(sabido(H), ( H = estimulo_sin_vigencia(_, _, _), hecho(H) ), S3b),
    findall(sabido(evento(T, Su, Mi)), ( hecho(evento(T, Su, Mi)),
                                         memberchk(Su, [abierto, efectivo_recibido]) ;
                                         hecho(evento(T, Su, Mi)), Su = aprobado(_) ), S4),
    Reglas = [regla(tasa_por_instante), regla(vigencia_del_estimulo), regla(redondeo_por_partida_y_por_total)],
    I1 = inferido(zona(S, Z), tasa_por_instante, [sucursal(S, Z)]),
    (   Est == conocido
    ->  I2 = inferido(instante_de_la_venta(M), ocurrencia, [])
    ;   I2 = inferido(instante_provisional(M), ocurrencia, [])
    ),
    I3 = inferido(tasa(R), vigencia_del_estimulo, F),
    (   RA == R -> I4 = [] ; I4 = [inferido(cruza_cambio_de_vigencia(A, M, RA, R), tasa_por_instante, [])] ),
    findall(inferido(diferencia_por_redondeo(Ta, Dif, Residuos), redondeo_por_partida_y_por_total, []),
            ( member(D, Desgloses), memberchk(tasa=Ta, D), memberchk(diferencia_centavos=Dif, D),
              Dif =\= 0, memberchk(residuos_centesimas=Residuos, D) ),
            I5),
    (   R = dudosa(_)
    ->  Desc = [desconocido(vigencia_del_estimulo_en(minuto(M)),
                            [publicacion_oficial_del_decreto_vigente, confirmacion_de_contabilidad])],
        ahora(Ah),
        findall(D1, ( member(D1, F), D1 = estimulo(_, _, _, sin_confirmar) ), Sc),
        findall(falta(confirmar_vigencia(Ta0, minuto(Desde), minuto(Hasta)), contabilidad,
                      [[-estimulo(Ta0, Desde, Hasta, sin_confirmar), +estimulo(Ta0, Desde, Hasta, Ah)],
                       [+estimulo_sin_vigencia(Desde, Hasta, Ah)]]),
                member(estimulo(Ta0, Desde, Hasta, sin_confirmar), Sc), Falta),
        riesgos_tasa(Desgloses, Met, Cobrado, Riesgos)
    ;   R = inferida(_)
    ->  Desc = [desconocido(confirmacion_reciente_de_la_vigencia, [publicacion_oficial_del_decreto_vigente])],
        Falta = [], Riesgos = []
    ;   Desc = [], Falta = [], Riesgos = []
    ),
    append([S1, S2, S3, S3b, S4, Reglas, [I1, I2, I3], I4, I5, Desc, Falta, Riesgos], Expl).

%   A quién se le falla con cada tasa equivocada, comparado con lo cobrado.
riesgos_tasa(Desgloses, Met, dinero(_, Cob), Riesgos) :-
    !,
    findall(riesgo(si_la_tasa_real_es(Ta), Quien, Como),
            ( member(D, Desgloses), memberchk(tasa=Ta, D), metodo_total(Met, D, Tot),
              Dif is Tot - Cob, Dif =\= 0,
              (   Dif > 0
              ->  Quien = tienda, Como = debe_la_diferencia_al_fisco(dinero(mxn, Dif))
              ;   Abs is -Dif, Quien = cliente, Como = pago_de_mas(dinero(mxn, Abs))
              ) ),
            RiesgosA),
    %  Y al revés: «corregir» a otra tasa cuando la cobrada era la buena.
    findall(riesgo(corregir_a_si_la_cobrada_era_la_buena(Ta), Quien, Como),
            ( member(D, Desgloses), memberchk(tasa=Ta, D), metodo_total(Met, D, Tot),
              Dif is Tot - Cob, Dif =\= 0,
              (   Dif > 0
              ->  Quien = cliente, Como = pagaria_de_mas(dinero(mxn, Dif))
              ;   Abs is -Dif, Quien = tienda, Como = devolveria_de_mas(dinero(mxn, Abs))
              ) ),
            RiesgosB),
    append(RiesgosA, RiesgosB, Riesgos0),
    (   Riesgos0 == []
    ->  Riesgos = [riesgo(asumir_una_tasa_sin_confirmar, tienda_o_cliente, depende_de_la_tasa_real)]
    ;   Riesgos = Riesgos0
    ).
riesgos_tasa(_, _, _, [riesgo(asumir_una_tasa_sin_confirmar, tienda_o_cliente, depende_de_la_tasa_real)]).
