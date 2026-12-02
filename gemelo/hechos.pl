/*  hechos.pl — Vocabulario de hechos y acceso único a ellos.

    Las reglas NUNCA consultan los hechos directamente: lo hacen con hecho/1.
    Así, una consulta hipotética (suponiendo/2) puede añadir o retirar hechos
    sin tocar el escenario original. Los supuestos viven en predicados
    thread_local: cada hilo del servidor ve solo los suyos y, al terminar la
    consulta, desaparecen.

    Vocabulario base (de CONTEXTO_AGENTES.md, sin renombrar) más los
    predicados que añade esta implementación.
*/
:- module(hechos,
          [ hecho/1,              % ?Hecho
            suponiendo/2,         % +Cambios, :Meta
            vocabulario/3,        % ?Nombre/Aridad, ?Origen, ?Descripcion
            hechos_base/1,        % -Lista de todos los hechos (sin supuestos)
            ahora/1,              % -Minuto
            en_hipotesis/0
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(error)).
:- use_module(datos_demo, []).

:- thread_local supuesto_agregado/1, supuesto_retirado/1.
:- meta_predicate suponiendo(+, 0).

%!  vocabulario(?Indicador, ?Origen, ?Descripcion)
%   Origen: base (CONTEXTO_AGENTES.md) | extension (esta implementación).

vocabulario(ahora/1, base, 'Instante del gemelo, en minutos desde un origen fijo.').
vocabulario(sucursal/2, base, 'sucursal(Sucursal, Zona). Zona: frontera | interior.').
vocabulario(turno/5, base, 'turno(Turno, Caja, Cajero, Apertura, Cierre). Cierre: minuto o abierto.').
vocabulario(rol/2, base, 'rol(Persona, Rol). Rol: cajero | gerente.').
vocabulario(ticket/3, base, 'ticket(Ticket, Turno, ClaveEnvio). La clave que lleva el envío de la venta por la red.').
vocabulario(partida/4, base, 'partida(Ticket, Producto, Cantidad, PrecioUnitario). Precio en centavos, antes de IVA.').
vocabulario(promocion/3, base, 'promocion(Promocion, Producto, Tipo). Tipo: promocion | cupon | cortesia.').
vocabulario(pago/4, base, 'pago(Ticket, Forma, Moneda, Monto). Forma de pago capturada; con tarjeta no prueba el cargo.').
vocabulario(tipo_cambio/3, base, 'tipo_cambio(Moneda, Valor, Minuto). Valor en diezmilésimos de peso.').
vocabulario(estimulo/4, base, 'estimulo(Tasa, Desde, Hasta, Confirmado). Confirmado: minuto o sin_confirmar.').
vocabulario(evento/3, base, 'evento(Ticket, Suceso, Minuto). Los sucesos de cobro llevan el envío: cobro_enviado(Envio, Clave, Monto), aprobado(Envio), rechazado(Envio), sin_respuesta(Envio).').
vocabulario(conteo/4, base, 'conteo(Turno, Tipo, Moneda, Monto). Tipo: fondo | retiro | contado.').

vocabulario(nombre/2, extension, 'nombre(Entidad, Texto). Nombre legible de una sucursal.').
vocabulario(caja/2, extension, 'caja(Caja, Sucursal).').
vocabulario(adscripcion/2, extension, 'adscripcion(Persona, Sucursal). Dónde trabaja (y autoriza) cada persona.').
vocabulario(producto/2, extension, 'producto(Producto, Nombre).').
vocabulario(inventario_inicial/3, extension, 'inventario_inicial(Sucursal, Producto, Cantidad).').
vocabulario(condicion/2, extension, 'condicion(Promocion, Condicion). cantidad_minima(N) | vigente(Desde, Hasta) | requiere_producto(P) | uso_unico.').
vocabulario(beneficio/2, extension, 'beneficio(Promocion, porcentaje(P)).').
vocabulario(excluyente/2, extension, 'excluyente(Promocion, Grupo). Dos descuentos del mismo grupo no se acumulan en una partida.').
vocabulario(reserva_cupon/4, extension, 'reserva_cupon(Cupon, Ticket, Secuencia, Minuto). Orden fijado por el servidor central.').
vocabulario(cortesia_capturada/5, extension, 'cortesia_capturada(Ticket, Producto, Porcentaje, Persona, Minuto).').
vocabulario(autorizacion/3, extension, 'autorizacion(Persona, Objeto, Minuto). Objeto: descuento(Ticket, Producto) | cancelacion(Ticket).').
vocabulario(solicitud_cancelacion/4, extension, 'solicitud_cancelacion(Ticket, Caja, Solicitante, Minuto).').
vocabulario(reembolso/4, extension, 'reembolso(Ticket, Forma, Moneda, Monto). Lo que se devolvió al ejecutar una cancelación.').
vocabulario(vuelto/3, extension, 'vuelto(Ticket, Moneda, Monto). Vuelto que el cajero entregó físicamente.').
vocabulario(total_registrado/2, extension, 'total_registrado(Ticket, Centavos). Total que la caja (simulación Erlang) calculó e imprimió; el gemelo lo audita, no lo usa como verdad.').
vocabulario(declaracion/4, extension, 'declaracion(Ticket, Quien, Afirmacion, Minuto). Lo que alguien dice; no es evidencia de cobro.').
vocabulario(estimulo_sin_vigencia/3, extension, 'estimulo_sin_vigencia(Desde, Hasta, Confirmado). Confirmación oficial de que NO hay estímulo en ese periodo.').

%!  hecho(?Hecho) is nondet.
%   Hecho del escenario, visto a través de los supuestos de la consulta en
%   curso (si los hay).

hecho(Hecho) :-
    (   nonvar(Hecho)
    ->  functor(Hecho, Nombre, Aridad),
        once(vocabulario(Nombre/Aridad, _, _))
    ;   vocabulario(Nombre/Aridad, _, _),
        functor(Hecho, Nombre, Aridad)
    ),
    (   base(Hecho),
        \+ retirado(Hecho)
    ;   supuesto_agregado(Hecho)
    ).

base(Hecho) :-
    functor(Hecho, Nombre, Aridad),
    current_predicate(datos_demo:Nombre/Aridad),
    datos_demo:Hecho.

retirado(Hecho) :-
    supuesto_retirado(Patron),
    subsumes_term(Patron, Hecho),
    !.

%!  ahora(-Minuto) is det.
%   El instante del gemelo (respetando una hipótesis que lo cambie).
ahora(Minuto) :-
    once(hecho(ahora(Minuto))).

en_hipotesis :-
    (   supuesto_agregado(_) -> true ; supuesto_retirado(_) ).

%!  suponiendo(+Cambios, :Meta)
%   Evalúa Meta como si Cambios fuera cierto, sin modificar el escenario.
%   Cambios es una lista de:
%     +Hecho     añade un hecho
%     -Patron    retira los hechos que el patrón subsume
%   Ejemplo: suponiendo([+evento(t03, rechazado(e32), 1475)], decide(t03, D, E)).
%   Los supuestos se deshacen al terminar (también si Meta falla o lanza un error).

suponiendo(Cambios, Meta) :-
    must_be(list, Cambios),
    maplist(valida_cambio, Cambios),
    setup_call_cleanup(maplist(aplica, Cambios),
                       Meta,
                       maplist(deshace, Cambios)).

valida_cambio(+Hecho) :- !, valida_hecho(Hecho).
valida_cambio(-Patron) :- !, valida_hecho(Patron).
valida_cambio(Otro) :-
    domain_error(cambio_hipotetico, Otro).

valida_hecho(Hecho) :-
    callable(Hecho),
    functor(Hecho, N, A),
    vocabulario(N/A, _, _),
    !.
valida_hecho(Hecho) :-
    domain_error(hecho_del_vocabulario, Hecho).

aplica(+Hecho)  :- assertz(supuesto_agregado(Hecho)).
aplica(-Patron) :- assertz(supuesto_retirado(Patron)).

deshace(+Hecho)  :- ignore(retract(supuesto_agregado(Hecho))).
deshace(-Patron) :- ignore(retract(supuesto_retirado(Patron))).

%!  hechos_base(-Hechos) is det.
%   Todos los hechos del escenario original (para auditar que una hipótesis
%   no los alteró).
hechos_base(Hechos) :-
    findall(H, ( vocabulario(N/A, _, _), functor(H, N, A), base(H) ), Hechos).
