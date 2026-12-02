/*  reglas/cancelacion.pl — Situación 2: el ticket de ayer que se cancela hoy.

    Lo ocurrido no se borra: se contrarresta. La venta original sigue
    «ocurrida»; la cancelación es un movimiento nuevo que se anota en el turno
    abierto donde se ejecuta, y el corte del turno original no cambia.

    Condiciones (tres valores):
      venta_original_ocurrida   la venta debe haber ocurrido
      dentro_del_plazo          desde que ocurrió hasta la solicitud
      una_sola_cancelacion      no se cancela dos veces
      autorizacion              la que corresponda (supuesto autoridad_cancelacion)
*/

%!  solicitud(+T, -Caja, -Solicitante, -Minuto) is semidet.
solicitud(T, Caja, S, M) :-
    once(hecho(solicitud_cancelacion(T, Caja, S, M))).

%!  turno_de_registro(+T, -Turno, -Minuto) is semidet.
%   Ejecutada: el turno abierto de la caja al ejecutarse. Solicitada: el
%   turno abierto de esa caja ahora (donde se anotaría).
turno_de_registro(T, Tu, M) :-
    solicitud(T, Caja, _, _),
    (   hecho(evento(T, cancelado, M)) -> true ; ahora(M) ),
    turno_en(Caja, M, Tu).

%!  autorizacion_requerida(+T, -Requisito) is det.
autorizacion_requerida(T, Req) :-
    solicitud(T, _, S, _),
    ticket_turno(T, TuO),
    (   turno_de_registro(T, TuR, _), TuR == TuO,
        \+ turno_cerrado(TuO, _),
        hecho(turno(TuO, _, S, _, _))
    ->  Req = ninguna(cajero_del_mismo_turno(S))
    ;   ticket_sucursal(T, Suc),
        Req = gerente_de(Suc)
    ).

condiciones_cancelacion(T, Conds) :-
    solicitud(T, _, _, MS),
    venta_ocurrida(T, VO, MO),
    ( integer(MO) -> OcurrioEn = minuto(MO) ; OcurrioEn = MO ),
    C1 = condicion(venta_original_ocurrida, VO, ocurrio_en(OcurrioEn)),
    parametro(plazo_cancelacion_min, Plazo),
    (   VO == si
    ->  Trans is MS - MO, ( Trans =< Plazo -> VP = si ; VP = no ),
        C2 = condicion(dentro_del_plazo, VP, transcurrido(duracion(Trans), plazo(duracion(Plazo))))
    ;   C2 = condicion(dentro_del_plazo, VO, sin_instante_de_venta)
    ),
    aggregate_all(count, hecho(evento(T, cancelado, _)), NC),
    ( NC =< 1 -> VU = si ; VU = no ),
    C3 = condicion(una_sola_cancelacion, VU, cancelaciones(NC)),
    autorizacion_requerida(T, Req),
    (   Req = ninguna(_)
    ->  C4 = condicion(autorizacion, si, Req)
    ;   autorizacion_vigente(cancelacion(T), T, ninguno, MS, G, MA)
    ->  C4 = condicion(autorizacion, si, autorizada_por(G, MA))
    ;   findall(A, autorizacion_no_valida(cancelacion(T), T, ninguno, MS, A), Inv),
        C4 = condicion(autorizacion, no, falta(Req, autorizaciones_no_validas(Inv)))
    ),
    Conds = [C1, C2, C3, C4].

veredicto_cancelacion(si, procede).
veredicto_cancelacion(no, no_procede).
veredicto_cancelacion(no_se_sabe, no_se_sabe).

%!  cancelacion_procede(+T, -V3) is det.
cancelacion_procede(T, V) :-
    condiciones_cancelacion(T, Conds),
    findall(X, member(condicion(_, X, _), Conds), Vs),
    todos3(Vs, V).

% ---------------------------------------------------------------------------
% Cuánto, cómo y en qué moneda se devuelve
% ---------------------------------------------------------------------------

%!  reembolso_debido(+T, -Lineas, -Motivo) is det.
reembolso_debido(T, Lineas, Motivo) :-
    total_cobrado(T, Total),
    (   hecho(pago(T, tarjeta, mxn, Tar)), venta_ocurrida(T, si, _)
    ->  LT = [[forma=tarjeta, monto=dinero(mxn, Tar), como=reverso_a_la_tarjeta]]
    ;   Tar = 0, LT = []
    ),
    Resto is Total - Tar,
    vuelto_teorico(T, Vuelto),
    findall(Mo-X, hecho(pago(T, efectivo, Mo, X)), Efe),
    (   Resto =< 0
    ->  LE = [], Motivo = solo_tarjeta
    ;   Vuelto =:= 0, Efe \== []
    ->  turno_de_registro(T, TuR, MR),
        findall(L, ( member(Mo-X, Efe), linea_misma_moneda(T, TuR, MR, Mo, X, L) ), LE),
        Motivo = sin_vuelto_misma_moneda
    ;   LE = [[forma=efectivo, monto=dinero(mxn, Resto), como=pesos_porque_hubo_vuelto_en_pesos]],
        Motivo = hubo_vuelto_en_pesos
    ),
    append(LT, LE, Lineas).

linea_misma_moneda(_, _, _, mxn, X, [forma=efectivo, monto=dinero(mxn, X), como=pesos_recibidos]).
linea_misma_moneda(T, TuR, MR, usd, X, L) :-
    efectivo_en_gaveta(TuR, usd, MR, Hay),
    (   Hay >= X
    ->  L = [forma=efectivo, monto=dinero(usd, X), como=mismos_dolares_recibidos]
    ;   tc_del_pago(T, TC), usd_a_mxn(X, TC, Mx),
        L = [forma=efectivo, monto=dinero(mxn, Mx), como=pesos_al_tipo_de_cambio_original]
    ).

reembolso_registrado(T, Lineas) :-
    findall([forma=F, monto=dinero(Mo, X)], hecho(reembolso(T, F, Mo, X)), Lineas).

coincide_reembolso(T, Debido, V) :-
    (   hecho(evento(T, cancelado, _))
    ->  reembolso_registrado(T, Reg),
        findall([forma=F, monto=M], ( member(L, Debido), memberchk(forma=F, L), memberchk(monto=M, L) ), D2),
        msort(D2, A), msort(Reg, B),
        ( A == B -> V = si ; V = no )
    ;   V = no_aplica
    ).

pasos_fiscales(timbrado, [cancelar_el_cfdi_timbrado_o_emitir_cfdi_de_egreso(por_confirmar),
                          conservar_la_referencia_al_cfdi_original]).
pasos_fiscales(fallido, [no_hay_cfdi_que_cancelar,
                         resolver_el_timbrado_pendiente_reflejando_la_cancelacion(por_confirmar)]).
pasos_fiscales(pendiente, Pasos) :- pasos_fiscales(fallido, Pasos).

otro_estado_fiscal(timbrado, pendiente).
otro_estado_fiscal(fallido, timbrado).
otro_estado_fiscal(pendiente, timbrado).

% ---------------------------------------------------------------------------
% Decisión: aspecto «cancelacion»
% ---------------------------------------------------------------------------

decide_cancelacion(T, decision(cancelacion, Ver, Datos, Pasos), Expl) :-
    solicitud(T, Caja, Solic, MS),
    condiciones_cancelacion(T, Conds),
    findall(X, member(condicion(_, X, _), Conds), Vs),
    todos3(Vs, V3),
    veredicto_cancelacion(V3, Ver),
    ( hecho(evento(T, cancelado, ME)) -> Estado = ejecutada(minuto(ME)) ; Estado = solicitada ),
    ticket_turno(T, TuO),
    ( turno_cerrado(TuO, CO) -> Cerrado = si(minuto(CO)) ; Cerrado = no ),
    turno_de_registro(T, TuR, _),
    autorizacion_requerida(T, Req),
    (   Req = gerente_de(_) -> quienes_pueden_autorizar(T, ninguno, Solic, Quienes) ; Quienes = [] ),
    (   member(condicion(autorizacion, si, autorizada_por(G, _)), Conds) -> Autorizo = G ; Autorizo = ninguna ),
    (   total_oficial(T, TasaO, _) -> true ; tasa_ticket(T, RT, _), TasaO = RT ),
    total_cobrado(T, Total),
    reembolso_debido(T, Debido, MotivoMoneda),
    coincide_reembolso(T, Debido, Coincide),
    reembolso_registrado(T, Registrado),
    (   hecho(pago(T, efectivo, usd, Usd))
    ->  tc_del_pago(T, TCO), ahora(Ah), tc_vigente(usd, Ah, TCH, _),
        usd_a_mxn(Usd, TCO, EqO), usd_a_mxn(Usd, TCH, EqH),
        TCs = [tipo_cambio_original=tc(TCO), tipo_cambio_hoy=tc(TCH),
               dolares_al_tc_original=dinero(mxn, EqO), dolares_al_tc_de_hoy=dinero(mxn, EqH)]
    ;   TCs = []
    ),
    findall([producto=P, cantidad=Q], hecho(partida(T, P, Q, _)), Inv),
    estado_timbrado(T, Timb),
    pasos_fiscales(Timb, Fiscal),
    otro_estado_fiscal(Timb, Otro), pasos_fiscales(Otro, FiscalOtro),
    append([ [ estado = Estado,
               caja_donde_se_pide = Caja,
               solicitada_por = Solic,
               solicitada_en = minuto(MS),
               turno_original = TuO,
               turno_original_cerrado = Cerrado,
               corte_original = no_se_modifica,
               turno_registro = TuR,
               autorizacion_requerida = Req,
               quien_puede_autorizar = Quienes,
               autorizada_por = Autorizo,
               tasa_original = TasaO,
               total_original = dinero(mxn, Total),
               reembolso_debido = Debido,
               moneda_del_reembolso = MotivoMoneda,
               reembolso_registrado = Registrado,
               reembolso_registrado_coincide = Coincide ],
             TCs,
             [ inventario = Inv,
               timbrado = Timb,
               fiscal = Fiscal,
               fiscal_si_el_timbrado_fuera_distinto = FiscalOtro ] ], Datos),
    pasos_cancelacion(Ver, Estado, Coincide, Quienes, TuR, Debido, Fiscal, Pasos),
    explicacion_cancelacion(T, Conds, TuO, TuR, Cerrado, Req, Quienes, TCs, Expl).

pasos_cancelacion(procede, solicitada, _, _, TuR, Debido, Fiscal, Pasos) :-
    append([[reembolsar(Debido), anotar_el_movimiento_en_el_turno(TuR),
             regresar_mercancia_al_inventario], Fiscal], Pasos).
pasos_cancelacion(procede, ejecutada(_), Coincide, _, _, Debido, Fiscal, Pasos) :-
    (   Coincide == no -> P0 = [corregir_el_reembolso(debido(Debido))] ; P0 = [] ),
    append([P0, Fiscal], Pasos).
pasos_cancelacion(no_procede, _, _, Quienes, _, _, _, Pasos) :-
    (   Quienes \== [] -> Pasos = [obtener_autorizacion_de(Quienes), no_reembolsar_todavia]
    ;   Pasos = [no_reembolsar] ).
pasos_cancelacion(no_se_sabe, _, _, _, _, _, _, [resolver_primero_si_la_venta_ocurrio, no_reembolsar_todavia]).

explicacion_cancelacion(T, Conds, TuO, TuR, Cerrado, Req, Quienes, TCs, Expl) :-
    findall(sabido(H), ( H = ticket(T, _, _), hecho(H) ), S0),
    findall(sabido(H), ( H = turno(TuO, _, _, _, _), hecho(H) ), S1),
    findall(sabido(H), ( H = pago(T, _, _, _), hecho(H) ), S2),
    findall(sabido(H), ( H = solicitud_cancelacion(T, _, _, _), hecho(H) ), S3),
    findall(sabido(H), ( H = autorizacion(_, cancelacion(T), _), hecho(H) ), S4),
    findall(sabido(evento(T, S, M)), ( hecho(evento(T, S, M)),
                                       memberchk(S, [efectivo_recibido, timbrado, timbrado_fallido, cancelado]) ), S5),
    findall(sabido(H), ( H = reembolso(T, _, _, _), hecho(H) ), S6),
    Reglas = [regla(lo_ocurrido_no_se_borra), regla(autoridad_cancelacion), regla(turno_contable),
              regla(moneda_devolucion), regla(inventario_devoluciones), regla(fiscal_por_confirmar)],
    (   venta_ocurrida(T, si, MO)
    ->  I0 = [inferido(venta_original_se_conserva(T, MO), lo_ocurrido_no_se_borra, [])]
    ;   I0 = [] ),
    I1 = [inferido(turno_de_registro(TuR), turno_contable, []),
          inferido(corte_original_intacto(TuO, Cerrado), turno_contable, []),
          inferido(autorizacion_requerida(Req), autoridad_cancelacion, [])],
    (   member(tipo_cambio_original=tc(TCO), TCs)
    ->  memberchk(tipo_cambio_hoy=tc(TCH), TCs),
        memberchk(dolares_al_tc_original=dinero(_, EO), TCs),
        memberchk(dolares_al_tc_de_hoy=dinero(_, EH), TCs),
        I2 = [inferido(se_usa_el_tipo_de_cambio_original(TCO, no_el_de_hoy(TCH)), moneda_devolucion, [])],
        Dif is EH - EO,
        (   Dif > 0
        ->  Rg = [riesgo(devolver_en_pesos_al_tipo_de_cambio_de_hoy, tienda, devuelve_de_mas(dinero(mxn, Dif)))]
        ;   Dif < 0
        ->  AD is -Dif,
            Rg = [riesgo(devolver_en_pesos_al_tipo_de_cambio_de_hoy, cliente, recibe_de_menos(dinero(mxn, AD)))]
        ;   Rg = [] )
    ;   I2 = [], Rg = []
    ),
    Rg2 = [riesgo(borrar_la_venta_original, tienda, descuadra_un_corte_ya_cerrado_y_pierde_la_trazabilidad),
           riesgo(cancelar_sin_la_autorizacion_que_corresponde, tienda, reembolso_sin_control)],
    ahora(A),
    findall(falta(autorizacion_de_cancelacion(T), Quienes, Alts),
            ( member(condicion(autorizacion, no, _), Conds),
              findall([+autorizacion(G, cancelacion(T), A)], member(G, Quienes), Alts) ),
            F1),
    append([S0, S1, S2, S3, S4, S5, S6, Reglas, Conds, I0, I1, I2, F1, Rg, Rg2], Expl).
