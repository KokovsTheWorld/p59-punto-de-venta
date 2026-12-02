/*  tests/reglas_tests.pl — Pruebas plunit del gemelo.

    Ejecutar desde gemelo/:
        swipl -g run_tests -t halt tests/reglas_tests.pl

    Cada bloque corresponde a una situación de PROBLEMA.md, en su orden.
    Las variantes de un caso se prueban con suponiendo/2 (hipótesis), que no
    modifica el escenario.
*/
:- use_module(library(plunit)).
:- use_module(library(lists)).
:- use_module(library(pairs)).
:- use_module('../hechos').
:- use_module('../reglas').
:- use_module('../consultas').

% Utilidades de prueba ------------------------------------------------------

dato(Datos, Clave, Valor) :- memberchk(Clave = Valor, Datos).

decision(E, Aspecto, Veredicto, Datos, Pasos, Expl) :-
    once(decide(E, decision(Aspecto, Veredicto, Datos, Pasos), Expl)).

% ===========================================================================
% Situación 1 — La venta que se quedó a medias
% ===========================================================================
:- begin_tests(situacion1_venta).

test(aprobada_es_ocurrida) :-
    decision(t04, venta, Ver, Datos, _, _),
    Ver == ocurrida,
    dato(Datos, ocurrio_en, minuto(1206)).

test(rechazada_es_no_ocurrida) :-
    decision(t05, venta, Ver, Datos, Pasos, _),
    Ver == no_ocurrida,
    dato(Datos, estado_proceso, rechazada),
    dato(Datos, mercancia, liberada),
    memberchk(liberar_mercancia, Pasos).

test(sin_respuesta_es_no_se_sabe) :-
    decision(t03, venta, Ver, Datos, _, _),
    Ver == no_se_sabe,
    dato(Datos, estado_proceso, pendiente_de_revision),
    dato(Datos, ocurrio_en, desconocido).

test(sin_respuesta_no_es_rechazado) :-
    estado_envio(t03, e31, S),
    S == sin_respuesta,
    \+ venta_ocurrida(t03, no, _).

test(misma_clave_es_un_solo_cobro, [nondet]) :-
    estado_clave(t03, k03, _, EnviosEstados),
    pairs_keys(EnviosEstados, Envios),
    Envios == [e31, e32],
    situacion(t03, reintento_duplicado, _),
    situacion(t04, reintento_duplicado, _).

test(reintento_misma_clave_aprobado_un_solo_cargo) :-
    claves_cobro(t04, Ks), Ks == [k04],
    \+ situacion(t04, doble_cargo, _),
    \+ situacion(t04, posible_doble_cargo, _).

test(claves_distintas_no_se_asumen_iguales, [nondet]) :-
    claves_cobro(t03, Ks),
    Ks == [k03, k03b],
    situacion(t03, posible_doble_cargo, _),
    decision(t03, venta, _, Datos, Pasos, _),
    dato(Datos, riesgo_doble_cargo, si([k03, k03b])),
    memberchk(no_reintentar_con_clave_nueva, Pasos).

test(efectivo_no_se_pierde_ni_se_da_por_vendido) :-
    decision(t03, venta, _, Datos, Pasos, Expl),
    dato(Datos, efectivo_recibido, [dinero(mxn, 20000)]),
    dato(Datos, destino_efectivo, en_custodia),
    dato(Datos, mercancia, apartada),
    memberchk(retener_mercancia, Pasos),
    memberchk(resguardar_efectivo_en_custodia([dinero(mxn, 20000)]), Pasos),
    memberchk(inferido(efectivo_en_custodia(_), _, _), Expl).

test(dice_que_evidencia_resolveria_la_duda) :-
    decision(t03, venta, _, _, _, Expl),
    memberchk(desconocido(resultado_del_cobro(k03), Ev), Expl),
    memberchk(respuesta_del_banco_para_la_clave(k03), Ev),
    memberchk(desconocido(resultado_del_cobro(k03b), _), Expl).

test(dice_a_quien_se_le_falla) :-
    decision(t03, venta, _, _, _, Expl),
    memberchk(riesgo(declarar_ocurrida_sin_aprobacion, tienda, _), Expl),
    memberchk(riesgo(declarar_no_ocurrida_si_el_banco_si_cobro, cliente, _), Expl).

test(la_declaracion_de_la_clienta_no_prueba_el_cobro, [nondet]) :-
    decision(t03, venta, _, _, _, Expl),
    memberchk(sabido(declaracion(t03, clienta, cargo_en_su_banco, _)), Expl),
    memberchk(inferido(declaracion_no_prueba_el_cobro(clienta, _), dicho_no_es_evidencia, _), Expl),
    venta_ocurrida(t03, no_se_sabe, _).

test(con_aprobacion_del_banco_ocurre) :-
    suponiendo([+evento(t03, aprobado(e32), 1474)],
               decision(t03, venta, Ver, Datos, _, _)),
    Ver == ocurrida,
    dato(Datos, ocurrio_en, minuto(1474)).

test(ambas_claves_aprobadas_es_doble_cargo, [nondet]) :-
    suponiendo([+evento(t03, aprobado(e32), 1474), +evento(t03, aprobado(e33), 1474)],
               ( situacion(t03, doble_cargo, _),
                 decision(t03, venta, Ver, _, Pasos, _) )),
    Ver == ocurrida,
    memberchk(reembolsar_cobro_duplicado([k03, k03b]), Pasos).

test(todas_rechazadas_no_ocurre_y_devuelve_efectivo) :-
    suponiendo([+evento(t03, rechazado(e32), 1474), +evento(t03, rechazado(e33), 1474)],
               decision(t03, venta, Ver, Datos, Pasos, _)),
    Ver == no_ocurrida,
    dato(Datos, destino_efectivo, por_devolver_al_cliente),
    memberchk(devolver_efectivo_al_cliente([dinero(mxn, 20000)]), Pasos).

test(antes_del_umbral_de_silencio_esta_en_espera) :-
    suponiendo([-ahora(_), +ahora(1468)],
               ( estado_envio(t03, e33, S),
                 decision(t03, venta, Ver, Datos, _, _) )),
    S == en_espera,
    Ver == no_se_sabe,
    dato(Datos, estado_proceso, procesando_pago).

test(cobro_aprobado_no_deja_dudas_ni_faltantes) :-
    forall(member(T, [t02, t04, t08]),
           ( once(decide(T, decision(venta, ocurrida, _, _), X)),
             \+ memberchk(desconocido(_, _), X),
             \+ memberchk(falta(_, _, _), X),
             \+ faltante(T, venta, _) )).

test(situacion_inversa_cobro_dudoso, [true(Ts == [t03, t12])]) :-
    findall(T, situacion(T, cobro_dudoso, _), Ts0),
    sort(Ts0, Ts).

test(historia_imposible_detectada, [nondet]) :-
    situacion(t12, historia_imposible, Ev),
    memberchk(inferido(incoherencia(respuesta_sin_envio_previo(e121, aprobado, 1402)), _, _), Ev),
    memberchk(inferido(incoherencia(aprobado_y_rechazado(e121)), _, _), Ev),
    venta_ocurrida(t12, no_se_sabe, _).

:- end_tests(situacion1_venta).

% ===========================================================================
% Situación 2 — El ticket de ayer que se cancela hoy
% ===========================================================================
:- begin_tests(situacion2_cancelacion).

test(cancelacion_autorizada_procede) :-
    decision(t02, cancelacion, Ver, Datos, _, _),
    Ver == procede,
    dato(Datos, autorizacion_requerida, gerente_de(s_tijuana)),
    dato(Datos, quien_puede_autorizar, [irma]),
    dato(Datos, autorizada_por, irma).

test(sin_autorizacion_no_procede_y_dice_quien) :-
    decision(t10, cancelacion, Ver, Datos, _, Expl),
    Ver == no_procede,
    dato(Datos, quien_puede_autorizar, [jorge]),
    memberchk(condicion(autorizacion, no, _), Expl),
    memberchk(falta(autorizacion_de_cancelacion(t10), [jorge], _), Expl).

test(se_registra_en_el_turno_actual) :-
    decision(t02, cancelacion, _, Datos, _, _),
    dato(Datos, turno_original, tu1_c2),
    dato(Datos, turno_original_cerrado, si(minuto(900))),
    dato(Datos, turno_registro, tu2_c2),
    dato(Datos, corte_original, no_se_modifica).

test(la_venta_original_no_se_borra, [nondet]) :-
    venta_ocurrida(t02, si, 605),
    estado_proceso(t02, cancelada),
    decision(t02, cancelacion, _, _, _, Expl),
    memberchk(inferido(venta_original_se_conserva(t02, 605), lo_ocurrido_no_se_borra, _), Expl).

test(devuelve_con_tasa_y_tipo_de_cambio_originales) :-
    decision(t02, cancelacion, _, Datos, _, _),
    dato(Datos, tasa_original, 8),
    dato(Datos, tipo_cambio_original, tc(180000)),
    dato(Datos, tipo_cambio_hoy, tc(185500)),
    dato(Datos, reembolso_debido, Debido),
    memberchk([forma=tarjeta, monto=dinero(mxn, 12337), como=reverso_a_la_tarjeta], Debido),
    memberchk([forma=efectivo, monto=dinero(usd, 1000), como=mismos_dolares_recibidos], Debido),
    dato(Datos, reembolso_registrado_coincide, si).

test(sin_dolares_en_gaveta_devuelve_pesos_al_tc_original) :-
    suponiendo([-conteo(tu2_c2, fondo, usd, _), +conteo(tu2_c2, fondo, usd, 0),
                -pago(t09, efectivo, usd, _), -pago(t11, efectivo, usd, _)],
               decision(t02, cancelacion, _, Datos, _, _)),
    dato(Datos, reembolso_debido, Debido),
    memberchk([forma=efectivo, monto=dinero(mxn, 18000), como=pesos_al_tipo_de_cambio_original], Debido).

test(inventario_regresa) :-
    decision(t02, cancelacion, _, Datos, _, _),
    dato(Datos, inventario, Inv),
    msort(Inv, [[producto=p04, cantidad=1], [producto=p08, cantidad=1]]).

test(timbrado_cambia_el_paso_fiscal) :-
    decision(t02, cancelacion, _, D1, _, _),
    dato(D1, timbrado, timbrado),
    dato(D1, fiscal, F1),
    memberchk(cancelar_el_cfdi_timbrado_o_emitir_cfdi_de_egreso(por_confirmar), F1),
    suponiendo([-evento(t02, timbrado, _)],
               decision(t02, cancelacion, _, D2, _, _)),
    dato(D2, timbrado, pendiente),
    dato(D2, fiscal, F2),
    memberchk(no_hay_cfdi_que_cancelar, F2),
    dato(D1, fiscal_si_el_timbrado_fuera_distinto, F2).

test(fuera_de_plazo_no_procede) :-
    suponiendo([-ahora(_), +ahora(20000),
                -solicitud_cancelacion(t10, _, _, _),
                +solicitud_cancelacion(t10, c3, gaby, 19990),
                +autorizacion(jorge, cancelacion(t10), 19995)],
               decision(t10, cancelacion, Ver, _, _, Expl)),
    Ver == no_procede,
    memberchk(condicion(dentro_del_plazo, no, _), Expl).

test(ejecutar_sin_autorizacion_es_historia_imposible) :-
    suponiendo([-autorizacion(irma, cancelacion(t02), _)],
               ( decision(t02, cancelacion, Ver, _, _, _),
                 once(situacion(t02, historia_imposible, Ev)) )),
    Ver == no_procede,
    memberchk(inferido(incoherencia(cancelacion_ejecutada_sin_proceder), _, _), Ev).

test(explicacion_recorre_la_cadena) :-
    decision(t02, cancelacion, _, _, _, Expl),
    memberchk(sabido(ticket(t02, tu1_c2, _)), Expl),
    memberchk(sabido(solicitud_cancelacion(t02, c2, fer, 1450)), Expl),
    memberchk(sabido(autorizacion(irma, cancelacion(t02), 1452)), Expl),
    memberchk(inferido(turno_de_registro(tu2_c2), turno_contable, _), Expl),
    memberchk(regla(moneda_devolucion), Expl),
    memberchk(riesgo(devolver_en_pesos_al_tipo_de_cambio_de_hoy, tienda, _), Expl).

:- end_tests(situacion2_cancelacion).

% ===========================================================================
% Situación 3 — ¿Qué tasa lleva esta partida?
% ===========================================================================
:- begin_tests(situacion3_tasa).

test(la_zona_cambia_la_tasa_de_la_misma_partida) :-
    % p02 en el interior (t10) y en la frontera (t11), ambas con vigencia confirmada
    decision(t10, tasa, V1, D1, _, _), V1 == cierta, dato(D1, tasa, cierta(16)),
    decision(t11, tasa, V2, D2, _, _), V2 == cierta, dato(D2, tasa, cierta(8)).

test(el_instante_de_la_venta_decide_no_la_apertura) :-
    decision(t06, tasa, Ver, Datos, _, _),
    Ver == dudosa,
    dato(Datos, abierto_en, minuto(1437)),
    dato(Datos, instante_de_la_venta, minuto(1441)),
    dato(Datos, cruza_cambio_de_vigencia, si(tasa_al_abrir(cierta(8)))),
    dato(Datos, tasa, dudosa([8, 16])).

test(vigencia_sin_confirmar_es_no_lo_se_con_que_confirmar) :-
    decision(t06, tasa, _, _, Pasos, Expl),
    memberchk(confirmar_la_vigencia_del_estimulo_en_fuente_oficial, Pasos),
    memberchk(desconocido(vigencia_del_estimulo_en(minuto(1441)), Ev), Expl),
    memberchk(publicacion_oficial_del_decreto_vigente, Ev),
    memberchk(falta(confirmar_vigencia(8, minuto(1440), _), contabilidad, _), Expl).

test(dice_a_quien_se_le_falla_con_cada_tasa) :-
    decision(t06, tasa, _, Datos, _, Expl),
    dato(Datos, cobrado_corresponde_a_la_tasa, [8]),
    memberchk(riesgo(si_la_tasa_real_es(16), tienda, debe_la_diferencia_al_fisco(dinero(mxn, 1836))), Expl),
    memberchk(riesgo(corregir_a_si_la_cobrada_era_la_buena(16), cliente, pagaria_de_mas(dinero(mxn, 1836))), Expl).

test(compara_los_dos_redondeos) :-
    decision(t06, tasa, _, Datos, _, _),
    dato(Datos, desgloses, [D8, D16]),
    dato(D8, total_por_partida, dinero(mxn, 24796)),
    dato(D8, total_por_total, dinero(mxn, 24797)),
    dato(D8, diferencia_centavos, -1),
    dato(D16, total_por_partida, dinero(mxn, 26632)),
    dato(D16, total_por_total, dinero(mxn, 26634)),
    dato(D16, diferencia_centavos, -2).

test(la_diferencia_de_centavos_se_explica_por_los_residuos) :-
    decision(t06, tasa, _, _, _, Expl),
    memberchk(inferido(diferencia_por_redondeo(8, -1, Res8), redondeo_por_partida_y_por_total, _), Expl),
    Res8 == [-20, -20, -20, -20],
    memberchk(inferido(diferencia_por_redondeo(16, -2, Res16), _, _), Expl),
    Res16 == [-40, -40, -40, -40].

test(al_confirmar_la_vigencia_la_tasa_es_cierta) :-
    suponiendo([-estimulo(8, 1440, _, sin_confirmar), +estimulo(8, 1440, 527039, 1470)],
               decision(t06, tasa, Ver, Datos, _, _)),
    Ver == cierta,
    dato(Datos, tasa, cierta(8)).

test(confirmado_sin_estimulo_es_16_y_el_total_no_cuadra) :-
    suponiendo([+estimulo_sin_vigencia(1440, 527039, 1470)],
               ( decision(t06, tasa, Ver, Datos, _, _),
                 once(situacion(t06, total_inconsistente, _)) )),
    Ver == cierta,
    dato(Datos, tasa, cierta(16)).

test(confirmacion_vieja_es_tasa_inferida) :-
    suponiendo([-estimulo(8, -525600, 1439, _), +estimulo(8, -525600, 1439, -100000)],
               ( decision(t01, tasa, Ver, _, Pasos, _),
                 once(situacion(t01, tasa_inferida, _)) )),
    Ver == inferida,
    memberchk(reconfirmar_la_vigencia_del_estimulo, Pasos).

test(sin_venta_no_hay_tasa) :-
    decision(t05, tasa, Ver, _, _, _),
    Ver == no_aplica.

test(situacion_inversa_tasa_dudosa, [true(Ts == [t03, t06])]) :-
    findall(T, situacion(T, tasa_dudosa, _), Ts0), sort(Ts0, Ts).

:- end_tests(situacion3_tasa).

% ===========================================================================
% Situación 4 — Una promoción, un cupón y un cajero con poca autoridad
% ===========================================================================
:- begin_tests(situacion4_descuentos).

aplicado(T, Id, P, Monto) :-
    decision(T, descuentos, _, Datos, _, _),
    dato(Datos, aplicados, Ap),
    member(A, Ap), dato(A, promocion, Id), dato(A, partida, P), dato(A, monto, Monto).

descartado(T, Id, P, Razon, Falta, Quien) :-
    decision(T, descuentos, _, Datos, _, _),
    dato(Datos, descartados, Des),
    member(D, Des), dato(D, promocion, Id), dato(D, partida, P),
    dato(D, razon, Razon), dato(D, que_falta, Falta), dato(D, quien_puede, Quien).

test(promocion_elegible_se_aplica, [nondet]) :-
    aplicado(t07, temporada_termo, p03, dinero(mxn, 5780)).

test(cupon_de_un_solo_uso_no_se_aplica_dos_veces, [nondet]) :-
    aplicado(t08, cupon_c15, p03, dinero(mxn, 8670)),
    descartado(t07, cupon_c15, p03, no_elegible(Rs), _, nadie),
    memberchk(cond(uso_unico, no, usado_por(t08)), Rs),
    \+ aplicado(t07, cupon_c15, _, _).

test(incompatibles_se_resuelven_por_beneficio, [nondet]) :-
    descartado(t08, temporada_termo, p03, incompatible_con(cupon_c15, dinero(mxn, 5780), dinero(mxn, 8670)), _, _).

test(sobre_el_tope_sin_autorizacion_no_se_aplica, [nondet]) :-
    descartado(t07, cortesia, p08, excede_tope_del_rol(cajero, 10, 15, _), autorizacion_de_gerente, [irma]),
    \+ aplicado(t07, cortesia, p08, _),
    once(situacion(t07, tope_excedido, _)).

test(con_autorizacion_vigente_se_aplica, [nondet]) :-
    decision(t09, descuentos, _, Datos, _, _),
    dato(Datos, aplicados, [A]),
    dato(A, autoridad, autorizada_por(irma, 1003)),
    dato(A, monto, dinero(mxn, 3980)).

test(autorizacion_vencida_no_sirve, [nondet]) :-
    suponiendo([+autorizacion(irma, descuento(t07, p08), 1500)],
               descartado(t07, cortesia, p08, excede_tope_del_rol(_, _, _, autorizaciones_no_validas(Inv)), _, _)),
    memberchk(autorizacion(irma, 1500, Motivos), Inv),
    memberchk(vencida(30), Motivos).

test(autorizar_la_cortesia_cambia_la_base) :-
    decision(t07, descuentos, _, D0, _, _),
    dato(D0, base_gravable, dinero(mxn, 75520)),
    suponiendo([+autorizacion(irma, descuento(t07, p08), 1390)],
               decision(t07, descuentos, _, D1, _, _)),
    dato(D1, base_gravable, dinero(mxn, 71995)).

test(sobre_todo_tope_es_captura_sospechosa, [nondet]) :-
    descartado(t11, cortesia, p02, excede_todo_tope(40, 30), _, []),
    once(situacion(t11, captura_sospechosa, _)).

test(cada_descartado_tiene_razon) :-
    forall(( es_ticket(T),
             decide(T, decision(descuentos, _, Datos, _), _),
             dato(Datos, descartados, Des), member(D, Des) ),
           ( dato(D, razon, R), nonvar(R), dato(D, que_falta, F), nonvar(F) )).

test(cupon_reservado_por_venta_en_duda_es_no_se_sabe) :-
    suponiendo([-evento(t08, aprobado(e81), _)],
               decision(t07, descuentos, Ver, Datos, _, _)),
    Ver == no_se_sabe,
    dato(Datos, descartados, Des),
    member(D, Des), dato(D, promocion, cupon_c15), dato(D, estado, no_se_sabe), !.

test(si_la_otra_venta_no_ocurre_el_cupon_se_libera, [nondet]) :-
    suponiendo([-evento(t08, aprobado(e81), _), +evento(t08, rechazado(e81), 1385)],
               ( aplicado(t07, cupon_c15, p03, M),
                 descartado(t07, temporada_termo, p03, incompatible_con(cupon_c15, _, _), _, _) )),
    M == dinero(mxn, 8670).

test(condicion_de_cantidad_dice_que_falta, [nondet]) :-
    suponiendo([-partida(t07, p03, _, _), +partida(t07, p03, 1, 28900)],
               descartado(t07, temporada_termo, p03, no_elegible(_), Falta, cliente)),
    Falta == llevar_al_menos(2).

test(orden_respecto_al_iva_explicado) :-
    decision(t07, descuentos, _, Datos, _, Expl),
    dato(Datos, orden_de_aplicacion, [promocion_o_cupon, cortesia, iva_sobre_la_base]),
    memberchk(regla(orden_descuentos), Expl).

:- end_tests(situacion4_descuentos).

% ===========================================================================
% Situación 5 — El corte que no cuadra
% ===========================================================================
:- begin_tests(situacion5_corte).

moneda(Datos, Mon, DM) :-
    dato(Datos, por_moneda, PM),
    member(DM, PM), dato(DM, moneda, Mon), !.

causa(DM, Causa, Monto) :-
    dato(DM, causas, Cs),
    member(C, Cs), dato(C, causa, Causa), dato(C, monto, Monto), !.

test(esperado_por_moneda_deducido) :-
    decision(tu2_c2, corte, _, Datos, _, _),
    moneda(Datos, mxn, M), moneda(Datos, usd, U),
    dato(M, fondo, dinero(mxn, 100000)),
    dato(M, esperado, dinero(mxn, 51334)),
    dato(U, esperado, dinero(usd, 6000)),
    dato(U, contado, dinero(usd, 6000)).

test(devoluciones_retiros_y_vueltos_entran_al_esperado) :-
    decision(tu2_c2, corte, _, Datos, _, _),
    moneda(Datos, mxn, M), moneda(Datos, usd, U),
    dato(M, retiros, dinero(mxn, 50000)),
    dato(M, vueltos_calculados, dinero(mxn, 1666)),      % t09 10.56 + t11 6.10
    dato(U, reembolsos, dinero(usd, 1000)),              % t02, ticket de ayer
    dato(U, entradas_por_ventas, dinero(usd, 2000)).

test(venta_en_proceso_es_no_se_sabe_no_no_cuadra) :-
    decision(tu2_c2, corte, Ver, Datos, Pasos, _),
    Ver == no_se_sabe,
    dato(Datos, ventas_en_proceso, [t03]),
    dato(Datos, puede_cerrarse, no),
    dato(Datos, cajero_puede_irse, si(entregando_la_custodia_al_gerente)),
    memberchk(no_cerrar_todavia, Pasos).

test(la_diferencia_se_parte_en_causas) :-
    decision(tu2_c2, corte, _, Datos, _, _),
    moneda(Datos, mxn, M),
    dato(M, diferencia, dinero(mxn, 20016)),
    causa(M, venta_en_proceso, dinero(mxn, 20000)),
    causa(M, redondeo_de_vuelto, dinero(mxn, 16)),
    dato(M, sin_explicar, dinero(mxn, 0)).

test(diferencia_no_explicada_queda_visible) :-
    decision(tu2_c1, corte, Ver, Datos, Pasos, Expl),
    Ver == no_cuadra,
    moneda(Datos, mxn, M),
    dato(M, diferencia, dinero(mxn, -5008)),
    causa(M, redondeo_de_vuelto, dinero(mxn, -8)),
    dato(M, sin_explicar, dinero(mxn, -5000)),
    dato(Datos, cajero_puede_irse, no(hasta_recontar_con_el_gerente)),
    memberchk(no_atribuir_al_cajero_sin_investigar, Pasos),
    memberchk(riesgo(cerrar_como_si_cuadrara, tienda, _), Expl).

test(redondeo_pequeno_cuadra) :-
    decision(tu1_c1, corte, Ver, Datos, _, _),
    Ver == cuadra,
    moneda(Datos, mxn, M),
    causa(M, redondeo_de_vuelto, dinero(mxn, -8)),
    dato(M, sin_explicar, dinero(mxn, 0)).

test(convertir_todo_al_tc_del_cierre_daria_un_descuadre_falso) :-
    decision(tu2_c2, corte, _, Datos, _, Expl),
    moneda(Datos, usd, U),
    dato(U, sin_explicar, dinero(usd, 0)),
    dato(Datos, comparacion_en_una_moneda, C),
    dato(C, diferencia_aparente, dinero(mxn, 2650)),
    dato(C, diferencia_falsa, dinero(mxn, 2650)),
    memberchk(inferido(comparacion_en_una_moneda_descartada(_, _), esperado_por_moneda, _), Expl).

test(el_corte_cerrado_no_cambia_con_la_cancelacion) :-
    decision(tu1_c2, corte, Ver, Datos, _, _),
    Ver == cuadra,
    suponiendo([-evento(t02, cancelado, _), -reembolso(t02, _, _, _),
                -solicitud_cancelacion(t02, _, _, _), -autorizacion(_, cancelacion(t02), _)],
               decision(tu1_c2, corte, Ver2, Datos2, _, _)),
    Ver2 == cuadra,
    Datos2 == Datos.

test(falta_el_conteo) :-
    decision(tu2_c3, corte, Ver, Datos, Pasos, Expl),
    Ver == no_se_sabe,
    dato(Datos, puede_cerrarse, no),
    memberchk(contar_el_efectivo_por_moneda, Pasos),
    memberchk(desconocido(conteo(mxn), _), Expl).

test(si_el_cobro_dudoso_se_rechaza_el_corte_se_puede_decidir) :-
    suponiendo([+evento(t03, rechazado(e32), 1474), +evento(t03, rechazado(e33), 1474)],
               decision(tu2_c2, corte, Ver, Datos, Pasos, _)),
    Ver == cuadra,
    moneda(Datos, mxn, M),
    causa(M, efectivo_por_devolver, dinero(mxn, 20000)),
    memberchk(devolver_al_cliente(t03, [dinero(mxn, 20000)]), Pasos).

test(si_el_cobro_dudoso_se_aprueba_tambien_cuadra) :-
    suponiendo([+evento(t03, aprobado(e32), 1474), +evento(t03, rechazado(e33), 1474)],
               decision(tu2_c2, corte, Ver, Datos, _, _)),
    Ver == cuadra,
    moneda(Datos, mxn, M),
    dato(M, entradas_por_ventas, dinero(mxn, 23000)).

test(cada_moneda_concilia_en_tres_valores) :-
    decision(tu2_c2, corte, _, D2, _, _),
    moneda(D2, mxn, M2), dato(M2, conciliada, no_se_sabe),   % venta en proceso
    moneda(D2, usd, U2), dato(U2, conciliada, si),
    decision(tu2_c1, corte, _, D1, _, _),
    moneda(D1, mxn, M1), dato(M1, conciliada, no),           % faltante sin explicar
    decision(tu2_c3, corte, _, D3, _, _),
    moneda(D3, mxn, M3), dato(M3, conciliada, no_se_sabe).   % falta el conteo

test(conteo_que_cuadraria_consulta_inversa) :-
    conteo_que_cuadraria(tu2_c1, mxn, Min, Max),
    Min == 123450, Max == 123650.

:- end_tests(situacion5_corte).

% ===========================================================================
% Contrato lógico y las cinco consultas de «Por qué no basta un script»
% ===========================================================================
:- begin_tests(contrato_logico).

test(decide_responde_para_todos_los_tickets_y_turnos) :-
    forall(es_ticket(T), once(decide(T, decision(venta, _, _, _), _))),
    forall(es_turno(Tu), once(decide(Tu, decision(corte, _, _, _), _))).

test(decide_da_las_demas_alternativas_sin_duplicados) :-
    findall(A, decide(t02, decision(A, _, _, _), _), As),
    As == [venta, tasa, cancelacion],
    findall(A, decide(t07, decision(A, _, _, _), _), Bs),
    Bs == [venta, tasa, descuentos].

test(decide_no_responde_por_entidades_inexistentes, [fail]) :-
    decide(t99, _, _).

test(situacion_en_ambas_direcciones) :-
    findall(S, situacion(t03, S, _), Ss0), msort(Ss0, Ss),
    Ss == [cobro_dudoso, posible_doble_cargo, reintento_duplicado, tasa_dudosa],
    findall(T, situacion(T, reintento_duplicado, _), Ts0), msort(Ts0, Ts),
    Ts == [t03, t04].

test(situacion_sin_pares_repetidos) :-
    findall(E-S, situacion(E, S, _), Pares),
    msort(Pares, Ord), sort(Pares, Unicos),
    Ord == Unicos.

test(todas_las_situaciones_del_contrato_tienen_un_caso) :-
    forall(member(S, [cobro_dudoso, reintento_duplicado, venta_ocurrida, tasa_dudosa,
                      descuento_no_elegible, tope_excedido, corte_pendiente, historia_imposible]),
           once(situacion(_, S, _))).

test(la_explicacion_distingue_sabido_inferido_desconocido) :-
    once(decide(t03, decision(venta, _, _, _), X)),
    memberchk(sabido(_), X),
    memberchk(inferido(_, _, _), X),
    memberchk(desconocido(_, _), X),
    memberchk(regla(_), X),
    memberchk(riesgo(_, _, _), X).

test(pregunta_1_decision) :-
    responde(1, [], R),
    memberchk(turno=tu2_c2, R), memberchk(respuesta=no, R), memberchk(corte=no_se_sabe, R).

test(pregunta_2_explicacion) :-
    responde(2, [], R),
    memberchk(respuesta=no_se_aplico(no_elegible(Rs)), R),
    memberchk(cond(uso_unico, no, usado_por(t08)), Rs),
    memberchk(cadena=C, R), memberchk(venta_del_otro_ticket=ocurrida, C).

test(pregunta_3_todas_las_respuestas) :-
    responde(3, [], R), memberchk(respuesta=[t03, t12], R),
    responde(3, [turno=tu2_c2], R2), memberchk(respuesta=[t03], R2),
    tickets_en_duda(tu2_c1, []).

test(pregunta_4_al_reves_y_verificada) :-
    responde(4, [], R),
    memberchk(respuesta=no_procede, R),
    memberchk(verificacion=[V], R),
    memberchk(cambio=[+autorizacion(jorge, cancelacion(t10), _)], V),
    memberchk(veredicto_resultante=procede, V).

test(pregunta_5_hipotesis_sin_tocar_los_hechos) :-
    hechos_base(Antes),
    responde(5, [], R),
    hechos_base(Despues),
    Antes == Despues,
    memberchk(hechos_originales_intactos=si, R),
    memberchk(respuesta=Comp, R),
    memberchk([entidad=t03, aspecto=venta, antes=no_se_sabe, despues=no_ocurrida|_], Comp),
    memberchk([entidad=tu2_c2, aspecto=corte, antes=no_se_sabe, despues=cuadra|_], Comp),
    once(decide(t03, decision(venta, V, _, _), _)), V == no_se_sabe.

test(la_hipotesis_se_deshace_aunque_falle) :-
    hechos_base(Antes),
    \+ suponiendo([+evento(t03, aprobado(e32), 1474)], fail),
    catch(suponiendo([+evento(t03, aprobado(e32), 1474)], throw(x)), x, true),
    hechos_base(Despues),
    Antes == Despues,
    \+ en_hipotesis.

test(hipotesis_rechaza_hechos_fuera_del_vocabulario, [throws(error(domain_error(hecho_del_vocabulario, _), _))]) :-
    suponiendo([+venta_ocurrida(t03)], true).

test(la_misma_regla_responde_las_cinco_preguntas) :-
    % ningún predicado nuevo por pregunta: las cinco usan decide/3
    forall(between(1, 5, N), once(responde(N, [], _))).

:- end_tests(contrato_logico).
