import 'package:flutter/material.dart';

import 'mensajes.dart';

// Error que ocupa la pantalla (por ejemplo, un listado que no se ha podido
// cargar), con un botón para volver a intentarlo
class VistaError extends StatelessWidget {
  final Object? error;
  final VoidCallback? alReintentar;

  const VistaError({super.key, required this.error, this.alReintentar});

  @override
  Widget build(BuildContext context) {
    final colorError = Theme.of(context).colorScheme.error;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: colorError),
            const SizedBox(height: 12),
            Text(
              mensajeDeError(error),
              textAlign: TextAlign.center,
              style: TextStyle(color: colorError),
            ),
            if (alReintentar != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: alReintentar,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
