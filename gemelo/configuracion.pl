/*  configuracion.pl — Parámetros y supuestos del gemelo, en un solo lugar.

    Cada parámetro declara de dónde sale:
      problema   cifra del problema original (../problema/readme.md)
      ejercicio_confirmado
                 supuesto de esta extensión que el estudiante CONFIRMÓ el
                 2026-11-26 (ver confirmacion_supuestos/2). Sigue siendo una
                 decisión del ejercicio, no un dato de una tienda real ni de
                 una norma.

    Para cambiar un umbral basta editar este archivo: ninguna regla repite
    estos valores.
*/
:- module(configuracion,
          [ parametro/2,            % ?Nombre, ?Valor
            parametro_info/5,       % ?Nombre, ?Valor, ?Unidad, ?Origen, ?Descripcion
            tope_rol/2,             % ?Rol, ?PorcentajeMaximo
            prioridad_tipo/2,       % ?TipoDescuento, ?Prioridad (menor gana el empate)
            supuesto_regla/3,       % ?Id, ?Origen, ?Texto
            confirmacion_supuestos/2 % ?Quien, ?Fecha
          ]).

%!  confirmacion_supuestos(?Quien, ?Fecha)
%   Quién confirmó los supuestos del ejercicio (parámetros, topes,
%   desempate y reglas de modelado) y cuándo.
confirmacion_supuestos(estudiante, '2026-11-26').

%!  parametro_info(?Nombre, ?Valor, ?Unidad, ?Origen, ?Descripcion)

parametro_info(tasa_iva_general, 16, porcentaje, problema,
    'IVA general de 16 %.').
parametro_info(silencio_terminal_min, 2, minutos, ejercicio_confirmado,
    'Minutos sin respuesta de la terminal tras un envío para tratar el cobro como sin desenlace (dudoso). Antes de eso el cobro está «en espera».').
parametro_info(antiguedad_max_confirmacion_min, 43200, minutos, ejercicio_confirmado,
    'Antigüedad máxima (30 días) de la última confirmación de la vigencia del estímulo fronterizo, medida desde el instante de la venta, para tratar la tasa como cierta. Con una confirmación más vieja la tasa es solo inferida.').
parametro_info(plazo_cancelacion_min, 10080, minutos, ejercicio_confirmado,
    'Plazo (7 días) para cancelar un ticket, contado desde que la venta ocurrió.').
parametro_info(vigencia_autorizacion_min, 30, minutos, ejercicio_confirmado,
    'Minutos que vale la autorización de un gerente, contados desde la captura del descuento o la solicitud de cancelación.').
parametro_info(redondeo_vuelto_max_centavos, 49, centavos, ejercicio_confirmado,
    'Diferencia máxima por ticket entre el vuelto calculado y el entregado que se acepta como redondeo (menos que una moneda de 50 centavos). Una diferencia mayor es un vuelto mal entregado y no se explica como redondeo.').
parametro_info(tolerancia_corte_mxn, 100, centavos, ejercicio_confirmado,
    'Diferencia sin explicar que se considera «pequeña» en pesos (1.00 MXN): el corte cuadra con la diferencia registrada.').
parametro_info(tolerancia_corte_usd, 0, centavos, ejercicio_confirmado,
    'Diferencia sin explicar aceptada en dólares: ninguna (los dólares no se redondean al dar vuelto, porque el vuelto es en pesos).').
parametro_info(metodo_redondeo_oficial, por_partida, metodo, ejercicio_confirmado,
    'Método con el que se imprime el ticket (el mismo que usa la parte en Erlang). El otro método se calcula para comparar.').

parametro(Nombre, Valor) :-
    parametro_info(Nombre, Valor, _, _, _).

%!  tope_rol(?Rol, ?Porcentaje)
%   Descuento manual (cortesía) máximo que cada rol puede capturar sin
%   autorización. Supuesto del ejercicio, confirmado por el estudiante.
tope_rol(cajero, 10).
tope_rol(gerente, 30).

%!  prioridad_tipo(?Tipo, ?Prioridad)
%   Desempate entre descuentos incompatibles que dan el MISMO beneficio:
%   gana el de menor prioridad. (Antes que esto, gana el de mayor beneficio
%   para el cliente.) Supuesto del ejercicio, confirmado por el estudiante.
prioridad_tipo(cupon, 1).
prioridad_tipo(promocion, 2).

%!  supuesto_regla(?Id, ?Origen, ?Texto)
%   Supuestos que no son un número, sino una decisión de modelado.
supuesto_regla(ocurrencia, ejercicio_confirmado,
    'Una venta ocurre cuando todas sus formas de pago están liquidadas: el efectivo registrado como recibido y cada parte con tarjeta con un cobro aprobado. El instante es el último de esos eventos.').
supuesto_regla(idempotencia, ejercicio_confirmado,
    'El banco respeta la clave de envío: dos envíos con la misma clave son un solo cobro lógico. Dos claves distintas son cobros distintos y pueden cobrarse los dos.').
supuesto_regla(dicho_no_es_evidencia, ejercicio_confirmado,
    'Lo que afirma un cliente queda registrado, pero no prueba una aprobación: la prueba es la respuesta del banco o de la terminal.').
supuesto_regla(tasa_por_instante, ejercicio_confirmado,
    'La tasa de IVA se determina por la zona de la sucursal y el instante en que la venta ocurre, no por el instante en que se abre el ticket.').
supuesto_regla(productos_gravados, ejercicio_confirmado,
    'Todos los productos del escenario gravan a la tasa general (o a la fronteriza). No se modelan tasa 0 ni exentos.').
supuesto_regla(orden_descuentos, ejercicio_confirmado,
    'Orden de aplicación: 1) promoción o cupón (incompatibles entre sí sobre la misma partida), 2) cortesía manual sobre lo que queda, 3) IVA sobre la base resultante.').
supuesto_regla(promociones_automaticas, ejercicio_confirmado,
    'Las promociones de temporada las aplica el sistema si se cumplen sus condiciones; los cupones se presentan y reservan; las cortesías las captura una persona.').
supuesto_regla(cupon_por_secuencia, ejercicio_confirmado,
    'Si dos cajas reservan el mismo cupón de un solo uso, gana la reserva con menor número de secuencia (el orden lo fija el servidor central, como el proceso de inventario de la parte Erlang). Si esa venta no ocurre, el cupón se libera.').
supuesto_regla(autoridad_cancelacion, ejercicio_confirmado,
    'El cajero de un turno abierto puede cancelar un ticket de su propio turno. Un ticket de otro turno, o de un turno cerrado, requiere autorización de un gerente de la sucursal del ticket.').
supuesto_regla(turno_contable, ejercicio_confirmado,
    'Un movimiento (devolución) se anota en el turno abierto de la caja donde se ejecuta, en el instante en que se ejecuta. El corte de un turno cerrado no se modifica.').
supuesto_regla(moneda_devolucion, ejercicio_confirmado,
    'Se devuelve por la misma forma de pago: la parte con tarjeta se reversa a la tarjeta. Si el ticket no tuvo vuelto, el efectivo se devuelve en la misma moneda y monto en que se recibió (los mismos dólares), siempre que la gaveta del turno actual los tenga; si no, en pesos al tipo de cambio del ticket original. Si hubo vuelto en pesos, la parte en efectivo se devuelve en pesos. El tipo de cambio de hoy no se usa.').
supuesto_regla(vuelto_en_pesos, ejercicio_confirmado,
    'El vuelto siempre se entrega en pesos. Los dólares se valoran a piso al tipo de cambio vigente en el instante del pago.').
supuesto_regla(efectivo_en_custodia, ejercicio_confirmado,
    'El efectivo de una venta en duda permanece en la gaveta: no es venta ni se pierde. Si la venta no ocurre, se devuelve al cliente.').
supuesto_regla(inventario_devoluciones, ejercicio_confirmado,
    'La mercancía de una venta cancelada regresa al inventario (no se modela la merma).').
supuesto_regla(fiscal_por_confirmar, ejercicio_confirmado,
    'Los pasos fiscales de una cancelación (cancelar el CFDI timbrado o emitir un CFDI de egreso; qué hacer con un timbrado pendiente) se indican como pasos a confirmar con quien lleve la contabilidad: el gemelo no fija reglas del SAT.').
