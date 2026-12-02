/*  reglas/comunes.pl — Lógica de tres valores y relaciones estructurales.
    Se incluye en el módulo reglas (ver ../reglas.pl).
*/

% ---------------------------------------------------------------------------
% Lógica de tres valores (Kleene fuerte): si | no | no_se_sabe.
% «no_se_sabe» NUNCA se convierte en «no» por falta de un hecho.
% ---------------------------------------------------------------------------

%!  y3(+A, +B, -R)   conjunción
y3(si, V, V).
y3(no, _, no).
y3(no_se_sabe, V, R) :- ( V == no -> R = no ; R = no_se_sabe ).

%!  o3(+A, +B, -R)   disyunción
o3(si, _, si).
o3(no, V, V).
o3(no_se_sabe, V, R) :- ( V == si -> R = si ; R = no_se_sabe ).

%!  no3(+A, -R)      negación
no3(si, no).
no3(no, si).
no3(no_se_sabe, no_se_sabe).

todos3(Vs, R)  :- foldl(acum_y3, Vs, si, R).
alguno3(Vs, R) :- foldl(acum_o3, Vs, no, R).

acum_y3(V, A0, A) :- y3(A0, V, A).
acum_o3(V, A0, A) :- o3(A0, V, A).

% ---------------------------------------------------------------------------
% Entidades y relaciones (estructura, no decisiones)
% ---------------------------------------------------------------------------

es_ticket(T) :- hecho(ticket(T, _, _)).
es_turno(Tu) :- hecho(turno(Tu, _, _, _, _)).

ticket_turno(T, Tu)    :- hecho(ticket(T, Tu, _)).
ticket_clave(T, K)     :- hecho(ticket(T, _, K)).
ticket_caja(T, C)      :- ticket_turno(T, Tu), hecho(turno(Tu, C, _, _, _)).
ticket_cajero(T, P)    :- ticket_turno(T, Tu), hecho(turno(Tu, _, P, _, _)).
ticket_sucursal(T, S)  :- ticket_caja(T, C), hecho(caja(C, S)).
ticket_zona(T, Z)      :- ticket_sucursal(T, S), hecho(sucursal(S, Z)).
turno_sucursal(Tu, S)  :- hecho(turno(Tu, C, _, _, _)), hecho(caja(C, S)).

%!  tickets_de_turno(+Turno, -Tickets) is det.
tickets_de_turno(Tu, Ts) :-
    findall(T, hecho(ticket(T, Tu, _)), Ts0),
    sort(Ts0, Ts).

%!  turno_en(+Caja, +Minuto, -Turno) is semidet.
%   Turno de la caja que estaba abierto en ese minuto.
turno_en(Caja, M, Tu) :-
    hecho(turno(Tu, Caja, _, A, C)),
    A =< M,
    ( C == abierto -> true ; M < C ),
    !.

%!  turno_actual(+Caja, -Turno) is semidet.
turno_actual(Caja, Tu) :-
    ahora(A),
    turno_en(Caja, A, Tu).

turno_cerrado(Tu, Cierre) :-
    hecho(turno(Tu, _, _, _, Cierre)),
    Cierre \== abierto.

apertura(T, M) :-
    once(hecho(evento(T, abierto, M))).

eventos_ticket(T, Eventos) :-
    findall(M-evento(T, S, M), hecho(evento(T, S, M)), Pares),
    keysort(Pares, Orden),
    pairs_values(Orden, Eventos).

% ---------------------------------------------------------------------------
% Dinero (centavos enteros) y tipo de cambio
% ---------------------------------------------------------------------------

%!  tc_vigente(+Moneda, +Minuto, -Valor, -Desde) is semidet.
%   Último tipo de cambio registrado en o antes de Minuto.
tc_vigente(Moneda, Minuto, Valor, Desde) :-
    aggregate_all(max(D, V),
                  ( hecho(tipo_cambio(Moneda, V, D)), D =< Minuto ),
                  max(Desde, Valor)).

%!  usd_a_mxn(+CentavosUSD, +TC, -CentavosMXN)
%   Los dólares se valoran a piso: la tienda nunca acredita de más.
usd_a_mxn(Usd, TC, Mxn) :-
    Mxn is (Usd * TC) // 10000.

%!  porcentaje_de(+Importe, +Pct, -Monto)   redondeo a medio centavo hacia arriba
porcentaje_de(Importe, Pct, Monto) :-
    Monto is (Importe * Pct + 50) // 100.

suma_lista(L, S) :- sum_list(L, S).

dinero(Moneda, Centavos, dinero(Moneda, Centavos)).
