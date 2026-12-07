import 'package:flutter/material.dart';

import '../../modelos/recibo.dart';
import '../../servicios/formato.dart';
import 'estados.dart';

// Un recibo con su periodo, meses, importe, vencimiento o pago, y su estado en
// color. La usan el gestor (con el titular y el botón de pago) y el cliente (sin
// ninguno de los dos), así que se ven igual en los dos sitios.
class TarjetaRecibo extends StatelessWidget {
  final Recibo recibo;

  // El gestor ve de quién es; el cliente ve el aparcamiento, que ya sabe que es suyo
  final bool mostrarTitular;

  // Solo para el gestor: los recibos pendientes o impagados llevan el botón
  // «Registrar pago». Con alPagar a null el botón se ve desactivado (por
  // ejemplo, mientras se registra otro pago).
  final bool conPago;
  final VoidCallback? alPagar;

  const TarjetaRecibo({
    super.key,
    required this.recibo,
    this.mostrarTitular = true,
    this.conPago = false,
    this.alPagar,
  });

  @override
  Widget build(BuildContext context) {
    final gris = TextStyle(color: Theme.of(context).colorScheme.outline);
    final fechaPago = recibo.fechaPago;
    final formaPago = recibo.formaPago;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    mostrarTitular
                        ? '${recibo.titular} · plaza ${recibo.plaza}'
                        : '${recibo.aparcamiento} · plaza ${recibo.plaza}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                EtiquetaEstado(
                  texto: textoEstadoRecibo(recibo.estado),
                  color: colorEstadoRecibo(recibo.estado),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${formatearFecha(recibo.periodoInicio)} – '
              '${formatearFecha(recibo.periodoFin)} · ${recibo.numeroMeses} '
              '${recibo.numeroMeses == 1 ? 'mes' : 'meses'} · '
              '${formatearImporte(recibo.importeTotal)}',
            ),
            Text(
              fechaPago != null && formaPago != null
                  ? 'Pagado el ${formatearFecha(fechaPago)} · '
                        '${textoFormaPago(formaPago)}'
                  : 'Vence el ${formatearFecha(recibo.fechaVencimiento)}',
              style: gris,
            ),
            if (conPago && recibo.sePuedePagar)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: alPagar,
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Registrar pago'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
