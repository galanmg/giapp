import 'package:flutter/material.dart';

import '../modelos/recibo.dart';
import '../servicios/api_servicio.dart';
import '../servicios/formato.dart';
import 'comunes/tarjeta_recibo.dart';
import 'comunes/vista_error.dart';

// Sección Mis recibos del cliente (RF-36): su histórico, con los impagados
// destacados arriba. Mismos colores de estado que en el gestor.
class PantallaMisRecibos extends StatefulWidget {
  const PantallaMisRecibos({super.key});

  @override
  State<PantallaMisRecibos> createState() => _PantallaMisRecibosState();
}

class _PantallaMisRecibosState extends State<PantallaMisRecibos> {
  late Future<List<Recibo>> _recibos = api.obtenerMisRecibos();

  Future<void> _recargar() async {
    final nuevos = api.obtenerMisRecibos();
    setState(() {
      _recibos = nuevos;
    });
    await nuevos.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Recibo>>(
      future: _recibos,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return VistaError(error: snapshot.error, alReintentar: _recargar);
        }

        final recibos = snapshot.data ?? [];
        final impagados = recibos.where((r) => r.estado == 'IMPAGADO').toList();
        final resto = recibos.where((r) => r.estado != 'IMPAGADO').toList();

        return RefreshIndicator(
          onRefresh: _recargar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              if (recibos.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Todavía no tienes recibos',
                    textAlign: TextAlign.center,
                  ),
                ),
              if (impagados.isNotEmpty) ...[
                _avisoImpagados(impagados),
                _titulo('Impagados'),
                for (final recibo in impagados)
                  TarjetaRecibo(recibo: recibo, mostrarTitular: false),
                if (resto.isNotEmpty) _titulo('Resto de recibos'),
              ],
              for (final recibo in resto)
                TarjetaRecibo(recibo: recibo, mostrarTitular: false),
            ],
          ),
        );
      },
    );
  }

  Widget _avisoImpagados(List<Recibo> impagados) {
    final colores = Theme.of(context).colorScheme;
    final total = impagados.fold<num>(0, (suma, r) => suma + r.importeTotal);
    final cantidad = impagados.length;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      color: colores.errorContainer,
      child: ListTile(
        leading: Icon(Icons.warning_amber, color: colores.onErrorContainer),
        title: Text(
          cantidad == 1
              ? 'Tienes un recibo impagado'
              : 'Tienes $cantidad recibos impagados',
          style: TextStyle(color: colores.onErrorContainer),
        ),
        subtitle: Text(
          'Total pendiente: ${formatearImporte(total)}. Ponte en contacto '
          'con tu aparcamiento para pagarlo.',
          style: TextStyle(color: colores.onErrorContainer),
        ),
      ),
    );
  }

  Widget _titulo(String texto) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        texto,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}
