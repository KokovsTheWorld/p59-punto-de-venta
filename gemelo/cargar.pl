/*  cargar.pl — Carga el gemelo completo en la consola de Prolog.

        swipl cargar.pl

    ?- decide(t03, D, X).
    ?- explica(t03).                    % lo mismo, redactado en español
    ?- situacion(T, cobro_dudoso, Ev).
    ?- responde(5, [], R).
*/
:- use_module(hechos).
:- use_module(configuracion).
:- use_module(reglas).
:- use_module(explicaciones).
:- use_module(consultas).
