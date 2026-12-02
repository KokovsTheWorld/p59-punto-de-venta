/*  reglas/historia.pl — Historias imposibles.

    Un hecho inexistente («no hay respuesta») no es lo mismo que un hecho
    contradictorio («el mismo envío fue aprobado y rechazado»). Estas reglas
    detectan secuencias de eventos que no pueden haber ocurrido así; cuando
    aparecen, el gemelo no decide sobre ellas como si fueran ciertas.
*/

%!  incoherencia(?T, -Problema) is nondet.
incoherencia(T, respuesta_sin_envio_previo(E, R, M)) :-
    es_ticket(T),
    respuesta(T, E, R, M),
    \+ ( envio(T, E, _, _, M0), M0 =< M ).
incoherencia(T, aprobado_y_rechazado(E)) :-
    es_ticket(T),
    respuesta(T, E, aprobado, _),
    respuesta(T, E, rechazado, _).
incoherencia(T, sin_apertura) :-
    es_ticket(T),
    \+ hecho(evento(T, abierto, _)).
incoherencia(T, evento_antes_de_la_apertura(S, M)) :-
    es_ticket(T),
    apertura(T, A),
    hecho(evento(T, S, M)),
    M < A.
incoherencia(T, evento_en_el_futuro(S, M)) :-
    es_ticket(T),
    ahora(Ahora),
    hecho(evento(T, S, M)),
    M > Ahora.
incoherencia(T, timbrado_antes_de_ocurrir(M, Ocurrio)) :-
    es_ticket(T),
    hecho(evento(T, timbrado, M)),
    venta_ocurrida(T, si, Ocurrio),
    M < Ocurrio.
incoherencia(T, timbrado_de_una_venta_no_ocurrida(M)) :-
    es_ticket(T),
    hecho(evento(T, timbrado, M)),
    venta_ocurrida(T, no, _).
incoherencia(T, cancelado_sin_venta(M)) :-
    es_ticket(T),
    hecho(evento(T, cancelado, M)),
    venta_ocurrida(T, no, _).
incoherencia(T, reembolso_sin_cancelacion) :-
    es_ticket(T),
    once(hecho(reembolso(T, _, _, _))),
    \+ hecho(evento(T, cancelado, _)).

incoherencia(T, cancelado_sin_solicitud) :-
    es_ticket(T),
    hecho(evento(T, cancelado, _)),
    \+ hecho(solicitud_cancelacion(T, _, _, _)).
incoherencia(T, cancelacion_ejecutada_sin_proceder) :-
    es_ticket(T),
    hecho(evento(T, cancelado, _)),
    once(hecho(solicitud_cancelacion(T, _, _, _))),
    cancelacion_procede(T, V),
    V \== si.

situacion_tipo(historia_imposible, ticket,
    'La secuencia de eventos no puede haber ocurrido así: hay que revisar la bitácora antes de decidir.').

detecta(historia_imposible, T, Evidencia) :-
    findall(inferido(incoherencia(P), historia_coherente, []), incoherencia(T, P), Evidencia),
    Evidencia \== [].
