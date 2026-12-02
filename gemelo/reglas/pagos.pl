/*  reglas/pagos.pl — Valor de los pagos, vuelto y efectivo en la gaveta.

    Nada de esto se guarda: el vuelto calculado, el valor en pesos de los
    dólares y el efectivo que debe haber en una gaveta se deducen de los pagos,
    del tipo de cambio vigente en el instante del pago y de los movimientos.
*/

%!  instante_pago_efectivo(+T, -M) is semidet.
instante_pago_efectivo(T, M) :-
    aggregate_all(min(X), hecho(evento(T, efectivo_recibido, X)), M).

%!  tc_del_pago(+T, -TC) is semidet.
%   Tipo de cambio vigente cuando se recibió el efectivo (o, si aún no se
%   recibe, al abrir el ticket).
tc_del_pago(T, TC) :-
    (   instante_pago_efectivo(T, M) -> true ; apertura(T, M) ),
    tc_vigente(usd, M, TC, _).

valor_mxn_pago(_, efectivo, mxn, X, X).
valor_mxn_pago(T, efectivo, usd, X, V) :- tc_del_pago(T, TC), usd_a_mxn(X, TC, V).
valor_mxn_pago(_, tarjeta, mxn, X, X).

%!  pagado_equivalente(+T, -Centavos) is det.   todo lo pagado, en pesos
pagado_equivalente(T, Total) :-
    findall(V, ( hecho(pago(T, F, Mo, X)), valor_mxn_pago(T, F, Mo, X, V) ), Vs),
    sum_list(Vs, Total).

%!  vuelto_teorico(+T, -Centavos) is semidet.
vuelto_teorico(T, V) :-
    total_cobrado(T, C),
    pagado_equivalente(T, P),
    V is P - C.

%!  vuelto_entregado(+T, -V3, -Centavos) is det.
%   Si no hay registro y el vuelto calculado es cero, no hubo vuelto.
vuelto_entregado(T, V3, X) :-
    (   hecho(vuelto(T, mxn, X0))  -> V3 = si, X = X0
    ;   vuelto_teorico(T, 0)        -> V3 = si, X = 0
    ;   V3 = no_se_sabe, X = 0
    ).

%!  efectivo_en_gaveta(+Turno, +Moneda, +Antes, -Monto) is det.
%   Efectivo físico que debe haber en la gaveta ANTES del minuto Antes:
%   fondo + efectivo recibido − vuelto entregado − reembolsos − retiros.
%   Incluye el efectivo en custodia de ventas en duda (está en la gaveta).
efectivo_en_gaveta(Tu, Mon, Antes, Monto) :-
    ( hecho(conteo(Tu, fondo, Mon, F)) -> true ; F = 0 ),
    tickets_de_turno(Tu, Ts),
    findall(X, ( member(T, Ts), instante_pago_efectivo(T, M), M < Antes,
                 hecho(pago(T, efectivo, Mon, X)) ), Entr),
    findall(X, ( Mon == mxn, member(T, Ts), instante_pago_efectivo(T, M), M < Antes,
                 vuelto_entregado(T, _, X) ), Vue),
    findall(X, ( reembolso_en_turno(T, Tu, M), M < Antes,
                 hecho(reembolso(T, efectivo, Mon, X)) ), Ree),
    findall(X, hecho(conteo(Tu, retiro, Mon, X)), Ret),
    maplist(sum_list, [Entr, Vue, Ree, Ret], [SE, SV, SR, SRt]),
    Monto is F + SE - SV - SR - SRt.

%!  reembolso_en_turno(?T, ?Turno, -Minuto) is nondet.
%   Una cancelación ejecutada se anota en el turno abierto de la caja donde
%   se ejecutó, en ese instante (supuesto turno_contable).
reembolso_en_turno(T, Tu, M) :-
    hecho(evento(T, cancelado, M)),
    once(hecho(solicitud_cancelacion(T, Caja, _, _))),
    turno_en(Caja, M, Tu).
