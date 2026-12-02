/*  reglas/corte.pl — Situación 5: el corte que no cuadra.

    Nadie guarda «efectivo esperado». El invariante del corte, por moneda y
    sin convertir nada al tipo de cambio del cierre, se escribe UNA vez:

        Esperado = Fondo + EntradasPorVentas − VueltosCalculados
                   − Reembolsos − Retiros
        Contado − Esperado = VentaEnProceso + EfectivoPorDevolver
                             + Redondeo + VueltoMalEntregado + SinExplicar

    Con clpfd la misma relación sirve en los dos sentidos: deduce el esperado
    a partir de los movimientos, o el rango de conteo que haría cuadrar el
    corte (conteo_que_cuadraria/4).

    Solo cuentan como entradas las ventas OCURRIDAS del turno. El efectivo de
    una venta en duda está en la gaveta pero no es venta: es una causa
    conocida de la diferencia y vuelve la respuesta «no se sabe todavía».
*/

moneda_corte(mxn).
moneda_corte(usd).

%!  invariante_corte(?F, ?En, ?Vu, ?Re, ?Ret, ?Esperado)
invariante_corte(F, En, Vu, Re, Ret, Esperado) :-
    Esperado #= F + En - Vu - Re - Ret.

%!  descomposicion(?Contado, ?Esperado, ?Causas, ?SinExplicar)
descomposicion(Contado, Esperado, Causas, SinExplicar) :-
    Contado - Esperado #= Causas + SinExplicar.

tolerancia(mxn, T) :- parametro(tolerancia_corte_mxn, T).
tolerancia(usd, T) :- parametro(tolerancia_corte_usd, T).

suma_movs(Movs, S) :-
    findall(X, member(mov(_, _, X), Movs), Xs),
    sum_list(Xs, S).

% ---------------------------------------------------------------------------
% Movimientos del turno por moneda (mov(Tipo, Ticket, Centavos))
% ---------------------------------------------------------------------------

ocurrida_en_turno(Tu, T) :-
    tickets_de_turno(Tu, Ts), member(T, Ts),
    venta_ocurrida(T, si, _).

entradas(Tu, Mon, Movs) :-
    findall(mov(venta, T, X), ( ocurrida_en_turno(Tu, T), hecho(pago(T, efectivo, Mon, X)) ), Movs).

vueltos(Tu, mxn, Movs) :- !,
    findall(mov(vuelto_calculado, T, V),
            ( ocurrida_en_turno(Tu, T), vuelto_teorico(T, V), V =\= 0 ), Movs).
vueltos(_, _, []).

reembolsos(Tu, Mon, Movs) :-
    findall(mov(reembolso, T, X),
            ( reembolso_en_turno(T, Tu, _), hecho(reembolso(T, efectivo, Mon, X)) ), Movs).

retiros(Tu, Mon, Movs) :-
    findall(mov(retiro, ninguno, X), hecho(conteo(Tu, retiro, Mon, X)), Movs).

%   Efectivo físico de ventas que no ocurrieron (en duda o rechazadas).
custodia(Tu, Mon, Tipo, Movs) :-
    findall(mov(Tipo, T, Neto),
            ( tickets_de_turno(Tu, Ts), member(T, Ts),
              \+ venta_ocurrida(T, si, _),
              estado_proceso(T, EP), tipo_custodia(EP, Tipo),
              hecho(evento(T, efectivo_recibido, _)),
              \+ hecho(evento(T, efectivo_devuelto, _)),
              hecho(pago(T, efectivo, Mon, X)),
              ( Mon == mxn, hecho(vuelto(T, mxn, Vu)) -> true ; Vu = 0 ),
              Neto is X - Vu ),
            Movs).

tipo_custodia(pendiente_de_revision, venta_en_proceso).
tipo_custodia(procesando_pago, venta_en_proceso).
tipo_custodia(abierta, venta_en_proceso).
tipo_custodia(rechazada, efectivo_por_devolver).

%   Redondeo del vuelto: calculado − entregado, por ticket.
redondeos(Tu, mxn, Redondeos, Errores, Desconocidos) :- !,
    parametro(redondeo_vuelto_max_centavos, Max),
    findall(T-D-V3, ( ocurrida_en_turno(Tu, T), vuelto_teorico(T, Vt),
                      vuelto_entregado(T, V3, Ve), D is Vt - Ve ), Ls),
    findall(mov(redondeo_de_vuelto, T, D), ( member(T-D-si, Ls), D =\= 0, abs(D) =< Max ), Redondeos),
    findall(mov(vuelto_mal_entregado, T, D), ( member(T-D-si, Ls), abs(D) > Max ), Errores),
    findall(T, member(T-_-no_se_sabe, Ls), Desconocidos).
redondeos(_, _, [], [], []).

% ---------------------------------------------------------------------------
% Análisis por moneda
% ---------------------------------------------------------------------------

%!  analisis_moneda(+Tu, +Mon, -A) is det.
analisis_moneda(Tu, Mon, A) :-
    ( hecho(conteo(Tu, fondo, Mon, F)) -> FondoV = si ; F = 0, FondoV = no_se_sabe ),
    entradas(Tu, Mon, En), suma_movs(En, SEn),
    vueltos(Tu, Mon, Vu),  suma_movs(Vu, SVu),
    reembolsos(Tu, Mon, Re), suma_movs(Re, SRe),
    retiros(Tu, Mon, Ret), suma_movs(Ret, SRet),
    invariante_corte(F, SEn, SVu, SRe, SRet, Esperado),
    custodia(Tu, Mon, venta_en_proceso, Cp), suma_movs(Cp, SCp),
    custodia(Tu, Mon, efectivo_por_devolver, Cd), suma_movs(Cd, SCd),
    redondeos(Tu, Mon, Rd, Err, DescVuelto), suma_movs(Rd, SRd), suma_movs(Err, SErr),
    tolerancia(Mon, Tol),
    (   hecho(conteo(Tu, contado, Mon, C))
    ->  Causas is SCp + SCd + SRd + SErr,
        descomposicion(C, Esperado, Causas, SinExp),
        Dif is C - Esperado,
        Contado = dinero(Mon, C), Diferencia = dinero(Mon, Dif), SinExplicar = dinero(Mon, SinExp),
        NoTolerable is SinExp + SErr,
        ( abs(NoTolerable) =< Tol -> Dentro = si ; Dentro = no )
    ;   Contado = desconocido, Diferencia = desconocido, SinExplicar = desconocido, Dentro = no_se_sabe
    ),
    %  ¿Esta moneda concilia? (tres valores): no se sabe mientras haya venta en
    %  proceso o falte el conteo, aunque la diferencia quede explicada.
    (   Dentro == no_se_sabe -> Conciliada = no_se_sabe
    ;   Dentro == no         -> Conciliada = no
    ;   Cp \== []            -> Conciliada = no_se_sabe
    ;   Conciliada = si
    ),
    findall([causa=Tipo, monto=dinero(Mon, S), tickets=Ts],
            ( member(Tipo-Ms, [venta_en_proceso-Cp, efectivo_por_devolver-Cd,
                               redondeo_de_vuelto-Rd, vuelto_mal_entregado-Err]),
              Ms \== [], suma_movs(Ms, S),
              findall(T, member(mov(_, T, _), Ms), Ts) ),
            CausasL),
    A = [ moneda = Mon,
          fondo = dinero(Mon, F),
          entradas_por_ventas = dinero(Mon, SEn),
          vueltos_calculados = dinero(Mon, SVu),
          reembolsos = dinero(Mon, SRe),
          retiros = dinero(Mon, SRet),
          esperado = dinero(Mon, Esperado),
          contado = Contado,
          diferencia = Diferencia,
          causas = CausasL,
          sin_explicar = SinExplicar,
          tolerancia = dinero(Mon, Tol),
          dentro_de_tolerancia = Dentro,
          conciliada = Conciliada,
          fondo_registrado = FondoV,
          vuelto_no_registrado = DescVuelto,
          movimientos = Movs ],
    append([En, Vu, Re, Ret, Cp, Cd, Rd, Err], Movs0),
    maplist(mov_dato(Mon), Movs0, Movs).

mov_dato(Mon, mov(Tipo, T, X), [tipo=Tipo, ticket=T, monto=dinero(Mon, X)]).

%!  conteo_que_cuadraria(+Tu, +Mon, -Min, -Max) is det.
%   Consulta al revés con el MISMO invariante: qué conteo haría cuadrar el
%   corte (sin explicar dentro de la tolerancia, sin vueltos mal entregados).
conteo_que_cuadraria(Tu, Mon, Min, Max) :-
    analisis_moneda(Tu, Mon, A),
    memberchk(esperado=dinero(_, E), A),
    memberchk(causas=Cs, A),
    findall(S, ( member(C, Cs), memberchk(causa=Ca, C), Ca \== vuelto_mal_entregado,
                 memberchk(monto=dinero(_, S), C) ), Ss),
    sum_list(Ss, Causas),
    tolerancia(Mon, Tol),
    NegTol is -Tol,
    SinExp in NegTol..Tol,
    descomposicion(Contado, E, Causas, SinExp),
    fd_inf(Contado, Min),
    fd_sup(Contado, Max).

% ---------------------------------------------------------------------------
% Comparación ingenua (todo a pesos al tipo de cambio del cierre)
% ---------------------------------------------------------------------------

comparacion_en_una_moneda(Tu, PM, C) :-
    once(( member(MXN, PM), memberchk(moneda=mxn, MXN) )),
    once(( member(USD, PM), memberchk(moneda=usd, USD) )),
    memberchk(contado=dinero(_, CM), MXN), memberchk(contado=dinero(_, CU), USD),
    memberchk(sin_explicar=dinero(_, SM), MXN), memberchk(sin_explicar=dinero(_, SU), USD),
    memberchk(movimientos=MovsU, USD),
    memberchk(fondo=dinero(_, FU), USD),
    ( MovsU \== [] ; FU > 0 ), !,
    hecho(turno(Tu, _, _, Ap, Ci)),
    ( Ci == abierto -> ahora(Mc) ; Mc = Ci ),
    tc_vigente(usd, Mc, TCc, _),
    tc_vigente(usd, Ap, TCa, _),
    usd_a_mxn(FU, TCa, FondoLibro),
    findall(V, ( member(Mv, MovsU), valor_libro_usd(Mv, TCc, V) ), Vs),
    sum_list(Vs, MovLibro),
    LibroUsd is FondoLibro + MovLibro,
    usd_a_mxn(CU, TCc, ContadoUsdHoy),
    memberchk(esperado=dinero(_, EM), MXN),
    memberchk(causas=CausasM, MXN),
    findall(S, ( member(X, CausasM), memberchk(monto=dinero(_, S), X) ), SsM), sum_list(SsM, CM0),
    memberchk(causas=CausasU, USD),
    findall(S, ( member(X, CausasU), memberchk(monto=dinero(_, S), X) ), SsU), sum_list(SsU, CU0),
    usd_a_mxn(CU0, TCc, CausasUsdHoy),
    Aparente is (CM + ContadoUsdHoy) - (EM + CM0) - (LibroUsd + CausasUsdHoy),
    usd_a_mxn(SU, TCc, SUmxn),
    Real is SM + SUmxn,
    Falsa is Aparente - Real,
    C = [ tipo_de_cambio_del_cierre = tc(TCc),
          dolares_contados_al_tc_del_cierre = dinero(mxn, ContadoUsdHoy),
          dolares_esperados_a_su_tc_original = dinero(mxn, LibroUsd),
          diferencia_aparente = dinero(mxn, Aparente),
          diferencia_real = dinero(mxn, Real),
          diferencia_falsa = dinero(mxn, Falsa),
          conclusion = se_descarta_porque_revalua_dolares_a_otro_tipo_de_cambio ].

valor_libro_usd(Mv, TCc, V) :-
    memberchk(tipo=Tipo, Mv), memberchk(ticket=T, Mv), memberchk(monto=dinero(_, X), Mv),
    valor_libro_tipo(Tipo, T, X, TCc, V).

%   Cada movimiento en dólares se valora al tipo de cambio de SU instante.
valor_libro_tipo(venta, T, X, _, V)     :- !, tc_del_pago(T, TC), usd_a_mxn(X, TC, V).
valor_libro_tipo(reembolso, T, X, _, V) :- !, tc_del_pago(T, TC), usd_a_mxn(X, TC, V0), V is -V0.
valor_libro_tipo(retiro, _, X, TCc, V)  :- !, usd_a_mxn(X, TCc, V0), V is -V0.
valor_libro_tipo(_, _, _, _, 0).        % las causas se valoran aparte

% ---------------------------------------------------------------------------
% Decisión: aspecto «corte»
% ---------------------------------------------------------------------------

decide_corte(Tu, decision(corte, Ver, Datos, Pasos), Expl) :-
    findall(A, ( moneda_corte(Mon), analisis_moneda(Tu, Mon, A) ), PM),
    tickets_de_turno(Tu, Ts),
    findall(T, ( member(T, Ts), en_proceso(T) ), Pend),
    findall(Mon, ( member(A, PM), memberchk(contado=desconocido, A), memberchk(moneda=Mon, A) ), SinConteo),
    findall(T, ( member(A, PM), memberchk(vuelto_no_registrado=L, A), member(T, L) ), SinVuelto),
    (   SinConteo \== []          -> Ver = no_se_sabe, Motivo = falta_el_conteo(SinConteo)
    ;   Pend \== []               -> Ver = no_se_sabe, Motivo = ventas_en_proceso(Pend)
    ;   SinVuelto \== []          -> Ver = no_se_sabe, Motivo = vuelto_no_registrado(SinVuelto)
    ;   forall(member(A, PM), memberchk(dentro_de_tolerancia=si, A))
    ->  Ver = cuadra, Motivo = diferencias_explicadas_o_dentro_de_tolerancia
    ;   Ver = no_cuadra, Motivo = diferencia_sin_explicar_fuera_de_tolerancia
    ),
    hecho(turno(Tu, Caja, Cajero, Ap, Ci)),
    ( Ci == abierto -> EstadoTurno = abierto ; EstadoTurno = cerrado(minuto(Ci)) ),
    (   Ver == cuadra, Ci == abierto -> PuedeCerrar = si
    ;   Ver == cuadra                -> PuedeCerrar = ya_cerrado
    ;   PuedeCerrar = no
    ),
    puede_irse(Ver, SinConteo, PM, Irse),
    findall([ticket=T, si_ocurre=pasa_a_ventas(Efe), si_no_ocurre=devolver_al_cliente(Efe)],
            ( member(T, Pend), efectivo_recibido(T, Efe) ), Desenlaces),
    (   comparacion_en_una_moneda(Tu, PM, Comp) -> true ; Comp = no_aplica ),
    Datos = [ caja = Caja, cajero = Cajero, apertura = minuto(Ap), turno = EstadoTurno,
              motivo = Motivo,
              por_moneda = PM,
              ventas_en_proceso = Pend,
              desenlaces_pendientes = Desenlaces,
              puede_cerrarse = PuedeCerrar,
              cajero_puede_irse = Irse,
              comparacion_en_una_moneda = Comp ],
    pasos_corte(Ver, Tu, PM, Pend, SinConteo, Ci, Pasos),
    explicacion_corte(Tu, Ver, PM, Pend, SinConteo, Comp, Expl).

puede_irse(cuadra, _, _, si) :- !.
puede_irse(no_se_sabe, SinConteo, _, no(falta_el_conteo)) :- SinConteo \== [], !.
puede_irse(no_se_sabe, _, PM, si(entregando_la_custodia_al_gerente)) :-
    forall(member(A, PM), memberchk(dentro_de_tolerancia=si, A)), !.
puede_irse(_, _, _, no(hasta_recontar_con_el_gerente)).

pasos_corte(_, _, _, _, SinConteo, _, [contar_el_efectivo_por_moneda]) :-
    SinConteo \== [], !.
pasos_corte(Ver, _, PM, Pend, _, Ci, Pasos) :-
    findall(devolver_al_cliente(T, Efe),
            ( member(A, PM), memberchk(causas=Cs, A), member(C, Cs),
              memberchk(causa=efectivo_por_devolver, C), memberchk(tickets=Ts, C),
              member(T, Ts), efectivo_recibido(T, Efe) ),
            Dev0),
    list_to_set(Dev0, Dev),
    (   Ver == cuadra, Ci == abierto -> Base = [cerrar_el_corte]
    ;   Ver == cuadra                -> Base = [ninguno_el_corte_ya_esta_cerrado]
    ;   Ver == no_cuadra
    ->  findall(levantar_acta_de_diferencia_si_persiste(SE),
                ( member(A, PM), memberchk(dentro_de_tolerancia=no, A), memberchk(sin_explicar=SE, A) ), Actas),
        append([[recontar_con_el_gerente, buscar_movimientos_no_registrados], Actas,
                [no_atribuir_al_cajero_sin_investigar]], Base)
    ;   findall(resolver_la_venta(T), member(T, Pend), Rs),
        append([[no_cerrar_todavia], Rs, [entregar_el_efectivo_en_custodia_al_gerente]], Base)
    ),
    append(Dev, Base, Pasos).

explicacion_corte(Tu, Ver, PM, Pend, SinConteo, Comp, Expl) :-
    findall(sabido(H), ( H = turno(Tu, _, _, _, _), hecho(H) ), S0),
    findall(sabido(H), ( H = conteo(Tu, _, _, _), hecho(H) ), S1),
    findall(sabido(H), ( reembolso_en_turno(T, Tu, _), H = reembolso(T, efectivo, _, _), hecho(H) ), S2),
    Reglas = [regla(invariante_corte), regla(esperado_por_moneda), regla(venta_en_proceso_no_es_descuadre),
              regla(efectivo_en_custodia), regla(turno_contable), regla(redondeo_de_vuelto)],
    findall(inferido(esperado(Mon, E), invariante_corte, []),
            ( member(A, PM), memberchk(moneda=Mon, A), memberchk(esperado=E, A) ), I1),
    findall(inferido(causa(Mon, Ca, M, Ts), Regla, []),
            ( member(A, PM), memberchk(moneda=Mon, A), memberchk(causas=Cs, A), member(C, Cs),
              memberchk(causa=Ca, C), memberchk(monto=M, C), memberchk(tickets=Ts, C),
              regla_causa(Ca, Regla) ), I2),
    findall(inferido(sin_explicar(Mon, SE), invariante_corte, []),
            ( member(A, PM), memberchk(moneda=Mon, A), memberchk(sin_explicar=SE, A), SE = dinero(_, X), X =\= 0 ), I3),
    findall(inferido(reembolso_de_otro_turno(T, TuO), turno_contable, []),
            ( reembolso_en_turno(T, Tu, _), ticket_turno(T, TuO), TuO \== Tu ), I4),
    (   Comp = [_|_]
    ->  memberchk(diferencia_aparente=Ap, Comp), memberchk(diferencia_real=Re, Comp),
        I5 = [inferido(comparacion_en_una_moneda_descartada(Ap, Re), esperado_por_moneda, [])]
    ;   I5 = [] ),
    findall(desconocido(desenlace_de_la_venta(T), [respuesta_del_banco_para_la_clave(K)]),
            ( member(T, Pend), claves_cobro(T, Ks), member(K, Ks),
              estado_clave(T, K, S, _), clave_valor3(S, no_se_sabe) ), D1),
    findall(desconocido(conteo(Mon), [conteo_de_la_cajera_con_testigo]), member(Mon, SinConteo), D2),
    findall(F, ( member(T, Pend), item_falta_venta(T, F) ), F1),
    findall(R, riesgo_corte(Ver, PM, R), Rg),
    append([S0, S1, S2, Reglas, I1, I2, I3, I4, I5, D1, D2, F1, Rg], Expl).

regla_causa(venta_en_proceso, venta_en_proceso_no_es_descuadre).
regla_causa(efectivo_por_devolver, efectivo_no_se_pierde).
regla_causa(redondeo_de_vuelto, redondeo_de_vuelto).
regla_causa(vuelto_mal_entregado, redondeo_de_vuelto).

riesgo_corte(Ver, PM, riesgo(cerrar_como_si_cuadrara, tienda, cierra_con_faltante_sin_explicar(SE))) :-
    Ver \== cuadra,
    member(A, PM), memberchk(sin_explicar=SE, A), SE = dinero(_, X), integer(X), X < 0,
    memberchk(dentro_de_tolerancia=no, A).
riesgo_corte(_, PM, riesgo(senalar_al_cajero_por_toda_la_diferencia, cajero, parte_la_explican(Ca, M))) :-
    member(A, PM), memberchk(causas=Cs, A), member(C, Cs),
    memberchk(causa=Ca, C), memberchk(monto=M, C).
riesgo_corte(no_se_sabe, _, riesgo(declarar_no_cuadra_por_una_venta_en_proceso, cajero, senalado_sin_motivo)).
