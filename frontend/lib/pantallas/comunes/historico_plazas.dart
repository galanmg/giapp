import 'package:flutter/material.dart';

import '../../modelos/cambio_plaza.dart';
import '../../servicios/formato.dart';
import 'mensajes.dart';

// Histórico de plazas de un contrato (RF-24), del cambio más antiguo al más
// reciente. Lo usan el detalle del contrato del gestor y Mis contratos del
// cliente. Con ocultarSiVacio (en la tarjeta del cliente), un contrato sin
// cambios no muestra nada, y si los tiene se ven con su propio título.
class HistoricoPlazas extends StatelessWidget {
  final Future<List<CambioPlaza>> cambios;
  final bool ocultarSiVacio;

  const HistoricoPlazas({
    super.key,
    required this.cambios,
    this.ocultarSiVacio = false,
  });

  @override
  Widget build(BuildContext context) {
    final gris = TextStyle(color: Theme.of(context).colorScheme.outline);

    return FutureBuilder<List<CambioPlaza>>(
      future: cambios,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ocultarSiVacio
              ? const SizedBox.shrink()
              : const Padding(
                  padding: EdgeInsets.all(8),
                  child: LinearProgressIndicator(),
                );
        }

        // Es información secundaria: un error aquí no debe tapar el contrato
        if (snapshot.hasError) {
          return ocultarSiVacio
              ? const SizedBox.shrink()
              : Text(
                  'No se ha podido cargar el histórico de plazas: '
                  '${mensajeDeError(snapshot.error)}',
                  style: gris,
                );
        }

        final lista = snapshot.data ?? [];

        if (lista.isEmpty) {
          return ocultarSiVacio
              ? const SizedBox.shrink()
              : Text('Sin cambios de plaza desde la entrada', style: gris);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ocultarSiVacio) ...[
              const SizedBox(height: 12),
              Text(
                'Cambios de plaza',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
            for (final cambio in lista)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.swap_horiz,
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${formatearFecha(cambio.fecha)}: de '
                        '${cambio.plazaAnterior} (${cambio.plantaAnterior}) a '
                        '${cambio.plazaNueva} (${cambio.plantaNueva})',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
