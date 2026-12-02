/*  servidor.pl — Servidor web del gemelo (SWI-Prolog, library(http/...)).

    Solo traduce HTTP <-> consultas. Ninguna regla del dominio vive aquí: cada
    ruta llama a decide/3, situacion/3, faltante/3, responde/3 o a las vistas
    de consultas.pl, y convierte el resultado a JSON con explicaciones.pl.

    Uso (desde gemelo/):
        swipl servidor.pl            puerto 8060
        swipl servidor.pl 9000       otro puerto
*/
:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/http_files)).
:- use_module(library(http/http_header)).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(pairs)).

:- use_module(hechos).
:- use_module(configuracion).
:- use_module(reglas).
:- use_module(explicaciones).
:- use_module(consultas).

:- initialization(main, main).

% Tipo MIME de las fuentes locales de la interfaz.
:- multifile mime:mime_extension/2.
mime:mime_extension(woff2, 'font/woff2').

% ---------------------------------------------------------------------------
% Rutas
% ---------------------------------------------------------------------------

:- http_handler(root(.),              servir_web,      [prefix]).
:- http_handler(root(api/estado),     api(estado),     []).
:- http_handler(root(api/cajas),      api(cajas),      []).
:- http_handler(root(api/tickets),    api(tickets),    [prefix]).
:- http_handler(root(api/turnos),     api(turnos),     [prefix]).
:- http_handler(root(api/decidir),    api(decidir),    [prefix]).
:- http_handler(root(api/situaciones), api(situaciones), []).
:- http_handler(root(api/preguntas),  api(preguntas),  [prefix]).
:- http_handler(root(api/hipotesis),  api(hipotesis),  []).
:- http_handler(root(api/supuestos),  api(supuestos),  []).
:- http_handler(root(api/verificar),  api(verificar),  []).
:- http_handler(root(api/reglas),     api(reglas),     []).
:- http_handler(root(api/vocabulario), api(vocabulario), []).
:- http_handler(root(api),            api(desconocida), [prefix]).

main(Argv) :-
    (   Argv = [A|_], atom_number(A, Puerto) -> true ; Puerto = 8060 ),
    http_server(http_dispatch, [port(Puerto)]),
    format("Gemelo digital #59 en http://localhost:~w/  (API en /api/estado)~n", [Puerto]),
    thread_get_message(_).

directorio_web(Dir) :-
    source_file(main(_), F),
    file_directory_name(F, Base),
    directory_file_path(Base, web, Dir).

servir_web(Req) :-
    directorio_web(Dir),
    http_reply_from_files(Dir, [indexes(['index.html'])], Req),
    !.
servir_web(Req) :-
    http_404([], Req).

% ---------------------------------------------------------------------------
% Envoltura común: errores comprensibles en JSON
% ---------------------------------------------------------------------------

api(Ruta, Req) :-
    catch(( ruta(Ruta, Req, Json) -> responde_json(200, Json)
          ; error_json(404, no_encontrado, 'No existe lo que se pidió.') ),
          E,
          maneja_error(E)).

maneja_error(http_error(Codigo, Tipo, Mensaje)) :- !,
    error_json(Codigo, Tipo, Mensaje).
maneja_error(error(existence_error(http_parameter, P), _)) :- !,
    format(atom(M), "Falta el parámetro «~w».", [P]),
    error_json(400, parametro_faltante, M).
maneja_error(error(type_error(T, V), _)) :- !,
    format(atom(M), "Parámetro inválido: se esperaba ~w y llegó «~w».", [T, V]),
    error_json(400, parametro_invalido, M).
maneja_error(error(domain_error(D, V), _)) :- !,
    format(atom(M), "Valor fuera de dominio (~w): «~w».", [D, V]),
    error_json(400, parametro_invalido, M).
maneja_error(E) :-
    format(atom(Txt), "~q", [E]),
    error_json(500, error_interno, Txt).

responde_json(Codigo, Json) :-
    reply_json_dict(Json, [status(Codigo), width(0)]).

error_json(Codigo, Tipo, Mensaje) :-
    reply_json_dict(_{error:Tipo, mensaje:Mensaje, codigo:Codigo}, [status(Codigo)]).

no_existe(Que, Id) :-
    format(atom(M), "No existe ~w «~w».", [Que, Id]),
    throw(http_error(404, no_encontrado, M)).

invalido(Mensaje) :-
    throw(http_error(400, parametro_invalido, Mensaje)).

%   Los identificadores del gemelo son átomos [a-z0-9_]: lo demás se rechaza
%   sin crear átomos nuevos a partir de la petición.
identificador(Texto, Id) :-
    atom_codes(Texto, Cs),
    Cs \== [],
    forall(member(C, Cs), ( code_type(C, csym), C < 128 )),
    !,
    atom_codes(Id, Cs).
identificador(Texto, _) :-
    format(atom(M), "Identificador inválido: «~w».", [Texto]),
    invalido(M).

segmentos(Req, Segs) :-
    (   memberchk(path_info(PI), Req) -> true ; PI = '' ),
    atomic_list_concat(Partes, '/', PI),
    exclude(==(''), Partes, Segs).

% ---------------------------------------------------------------------------
% Rutas -> consultas
% ---------------------------------------------------------------------------

ruta(estado, _, J) :-
    estado_general(E),
    findall(S, hecho(sucursal(S, _)), Ss),
    respuesta_json([sucursales=Ss|E], J).

ruta(cajas, _, J) :-
    cajas(L),
    termino_json(L, J).

ruta(tickets, Req, J) :-
    segmentos(Req, Segs),
    ruta_tickets(Segs, J).

ruta(turnos, Req, J) :-
    segmentos(Req, Segs),
    ruta_turnos(Segs, J).

ruta(decidir, Req, J) :-
    segmentos(Req, Segs),
    (   Segs = [IdT] -> true ; invalido('Use /api/decidir/<ticket o turno>.') ),
    identificador(IdT, Id),
    http_parameters(Req, [aspecto(AspT, [optional(true)])]),
    (   entidad(Id, Tipo) -> true ; no_existe(entidad, Id) ),
    (   var(AspT) -> true
    ;   identificador(AspT, Asp),
        ( aspecto(Tipo, Id, Asp) -> true
        ; format(atom(M), "La entidad «~w» no tiene el aspecto «~w».", [Id, Asp]), invalido(M) )
    ),
    findall(D-X, ( decide(Id, D, X), D = decision(A, _, _, _), ( var(Asp) -> true ; A == Asp ) ), DXs),
    maplist(dx_json, DXs, DJ),
    J = _{entidad:Id, tipo:Tipo, decisiones:DJ}.

ruta(situaciones, Req, J) :-
    http_parameters(Req, [ situacion(ST, [optional(true)]),
                           entidad(ET, [optional(true)]) ]),
    (   var(ST) -> true
    ;   identificador(ST, S),
        ( situacion_tipo(S, _, _) -> true ; format(atom(M), "Situación desconocida: «~w».", [S]), invalido(M) )
    ),
    (   var(ET) -> true
    ;   identificador(ET, E),
        ( entidad(E, _) -> true ; no_existe(entidad, E) )
    ),
    lista_situaciones(E, S, L),
    maplist(situacion_json, L, LJ),
    findall(_{situacion:Si, entidad:TipoE, descripcion:De, gravedad:G},
            ( situacion_tipo(Si, TipoE, De), gravedad_situacion(Si, G) ), Catalogo),
    J = _{situaciones:LJ, catalogo:Catalogo}.

ruta(preguntas, Req, J) :-
    segmentos(Req, Segs),
    (   Segs == []
    ->  findall(_{numero:N, pregunta:T, tipo:Ti, tipo_texto:TT, parametros:PJ},
                ( pregunta(N, T, Ti, P), termino_json(P, PJ), humano(Ti, TT0), capitaliza(TT0, TT) ), L),
        J = _{preguntas:L}
    ;   Segs = [NT], atom_number(NT, N), integer(N), pregunta(N, _, _, Def)
    ->  findall(K=V, ( member(K=_, Def),
                           Spec =.. [K, VT, [optional(true)]],
                           http_parameters(Req, [Spec]),
                           nonvar(VT), identificador(VT, V) ), Params),
        (   responde(N, Params, R) -> respuesta_json(R, J)
        ;   invalido('No se pudo responder con esos parámetros (¿existe la entidad?).') )
    ;   invalido('Las preguntas van del 1 al 5.')
    ).

ruta(hipotesis, Req, J) :-
    http_parameters(Req, [ ticket(TT, []),
                           tipo(TipoT, [optional(true), default(rechazo)]),
                           clave(KT, [optional(true)]) ]),
    identificador(TT, T),
    ( es_ticket(T) -> true ; no_existe(ticket, T) ),
    identificador(TipoT, Tipo0),
    (   Tipo0 == rechazo -> Tipo = rechazo
    ;   Tipo0 == aprobacion, nonvar(KT) -> identificador(KT, K), Tipo = aprobacion(K)
    ;   invalido('tipo debe ser «rechazo» o «aprobacion» (con clave=...).')
    ),
    hipotesis(Tipo, T, Cambios),
    ( Cambios == [] -> invalido('El ticket no tiene cobros sin desenlace: no hay hipótesis que evaluar.') ; true ),
    ticket_turno(T, Tu),
    hechos_base(Antes),
    que_pasaria_si(Cambios, [T, Tu], Comp),
    hechos_base(Despues),
    ( Antes == Despues -> Intactos = si ; Intactos = no ),
    findall(F, ( member(F0, Comp), exclude(es_decision_kv, F0, F) ), Resumen),
    findall(D, ( member(F0, Comp), memberchk(decision_despues=D, F0) ), Decs),
    respuesta_json([ticket=T, tipo=Tipo, supuestos=Cambios, respuesta=Resumen,
                    hechos_originales_intactos=Intactos, decisiones=Decs], J).

% GET /api/verificar?entidad=t10&aspecto=cancelacion&falta=0&alternativa=0
ruta(verificar, Req, J) :-
    http_parameters(Req, [ entidad(ET, []), aspecto(AT, []),
                           falta(NF, [integer, default(0)]),
                           alternativa(NA, [integer, default(0)]) ]),
    identificador(ET, E), identificador(AT, A),
    ( entidad(E, Tipo) -> true ; no_existe(entidad, E) ),
    ( aspecto(Tipo, E, A) -> true ; invalido('Esa entidad no tiene ese aspecto.') ),
    (   verifica_falta(E, A, NF, NA, R) -> respuesta_json(R, J)
    ;   invalido('No existe ese faltante o esa alternativa para la decisión.')
    ).

ruta(supuestos, _, J) :-
    supuestos(S),
    termino_json(S, J).

ruta(reglas, _, J) :-
    findall(_{id:Id, texto:T}, regla_texto(Id, T), L),
    J = _{reglas:L}.

ruta(vocabulario, _, J) :-
    findall(_{predicado:PS, origen:O, descripcion:D},
            ( vocabulario(N/A, O, D), format(string(PS), "~w/~w", [N, A]) ), L),
    J = _{vocabulario:L}.

ruta(desconocida, Req, _) :-
    memberchk(path(P), Req),
    format(atom(M), "No existe la ruta «~w». Consulte /api/estado.", [P]),
    throw(http_error(404, ruta_desconocida, M)).

es_decision_kv(decision_despues=_).

% --- /api/tickets ----------------------------------------------------------

ruta_tickets([], J) :- !,
    lista_tickets(L),
    termino_json(L, J0),
    J = _{tickets:J0}.
ruta_tickets([IdT|Resto], J) :-
    identificador(IdT, T),
    ( es_ticket(T) -> true ; no_existe(ticket, T) ),
    ruta_ticket(Resto, T, J).

ruta_ticket([], T, J) :- !,
    ficha_ticket(T, F),
    respuesta_json(F, J).
ruta_ticket([eventos], T, J) :- !,
    eventos_ticket(T, Evs),
    maplist(evento_json, Evs, EJ),
    J = _{ticket:T, eventos:EJ}.
ruta_ticket([faltantes], T, J) :- !,
    findall(A-I, faltante(T, A, I), Ps0),
    list_to_set(Ps0, Ps),
    findall(_{aspecto:A, elemento:IJ}, ( member(A-I, Ps), item_json(I, IJ) ), FJ),
    findall(_{aspecto:A, veredicto:V}, decide(T, decision(A, V, _, _), _), Vs),
    J = _{ticket:T, decisiones_actuales:Vs, faltantes:FJ}.
ruta_ticket([decision], T, J) :- !,
    decisiones(T, DXs), maplist(dx_json, DXs, DJ),
    J = _{ticket:T, decisiones:DJ}.
ruta_ticket(Otro, T, _) :-
    atomic_list_concat(Otro, '/', O),
    format(atom(M), "Ruta desconocida para el ticket «~w»: «~w».", [T, O]),
    throw(http_error(404, ruta_desconocida, M)).

% --- /api/turnos -----------------------------------------------------------

ruta_turnos([], J) :- !,
    lista_turnos(L),
    termino_json(L, J0),
    J = _{turnos:J0}.
ruta_turnos([IdT|Resto], J) :-
    identificador(IdT, Tu),
    ( es_turno(Tu) -> true ; no_existe(turno, Tu) ),
    ruta_turno(Resto, Tu, J).

ruta_turno([], Tu, J) :- !,
    ficha_turno(Tu, F),
    respuesta_json(F, J).
ruta_turno([corte], Tu, J) :- !,
    once(decide(Tu, D, X)),
    dx_json(D-X, DJ),
    findall(Mo=[min=dinero(Mo, Mi), max=dinero(Mo, Ma)],
            ( member(Mo, [mxn, usd]), conteo_que_cuadraria(Tu, Mo, Mi, Ma) ), Rangos),
    termino_json(Rangos, RJ),
    J = DJ.put(_{turno:Tu, conteo_que_cuadraria:RJ}).
ruta_turno(Otro, Tu, _) :-
    atomic_list_concat(Otro, '/', O),
    format(atom(M), "Ruta desconocida para el turno «~w»: «~w».", [Tu, O]),
    throw(http_error(404, ruta_desconocida, M)).

% ---------------------------------------------------------------------------
% Conversión a JSON de respuestas con decisiones y explicaciones
% ---------------------------------------------------------------------------

dx_json(D-X, _{decision:DJ, explicacion:XJ}) :-
    decision_json(D, DJ),
    explicacion_json(X, XJ).

evento_json(evento(T, S, M), _{ticket:T, minuto:MJ, suceso:SS, descripcion:De, texto:Tx}) :-
    termino_json(minuto(M), MJ),
    format(string(SS), "~q", [S]),
    explicaciones:texto_suceso(S, De0), capitaliza(De0, De),
    explicaciones:texto_item(sabido(evento(T, S, M)), Tx).

situacion_json(L, J) :-
    select(evidencia=Ev, L, L2),
    termino_json(L2, J0),
    maplist(item_json, Ev, EvJ),
    J = J0.put(evidencia, EvJ).

%!  respuesta_json(+ListaKV, -Dict)
%   Como termino_json/2, pero las claves con decisiones o explicaciones se
%   convierten con su texto generado en Prolog.
respuesta_json(L, D) :-
    findall(K-J, ( member(K=V, L), valor_json(K, V, J) ), Ps),
    dict_pairs(D, _, Ps).

valor_json(decision, D, J) :- !, decision_json(D, J).
valor_json(decisiones, Ds, J) :- !,
    maplist(una_decision_json, Ds, J).
valor_json(explicacion, X, J) :- !, explicacion_json(X, J).
valor_json(faltantes, Is, J) :- !, maplist(item_json, Is, J).
valor_json(eventos, Evs, J) :- !, maplist(evento_json, Evs, J).
valor_json(situaciones_detalle, Ss, J) :- !, maplist(situacion_json, Ss, J).
valor_json(desenlaces_verificados, Ds, J) :- !, maplist(desenlace_json, Ds, J).
valor_json(_, V, J) :- termino_json(V, J).

desenlace_json(L, J) :-
    select(pasos=Ps, L, L2),
    termino_json(L2, J0),
    maplist(explicaciones:paso_json, Ps, PJ),
    J = J0.put(pasos, PJ).

una_decision_json(D-X, J) :- !, dx_json(D-X, J).
una_decision_json(D, J) :- decision_json(D, J).
