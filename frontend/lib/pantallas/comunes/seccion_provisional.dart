import 'package:flutter/material.dart';

// Hueco para una sección que todavía no está hecha
class SeccionProvisional extends StatelessWidget {
  final String titulo;
  final IconData icono;

  const SeccionProvisional({
    super.key,
    required this.titulo,
    required this.icono,
  });

  @override
  Widget build(BuildContext context) {
    final gris = Theme.of(context).colorScheme.outline;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 48, color: gris),
            const SizedBox(height: 12),
            Text(titulo, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Esta sección todavía no está disponible',
              style: TextStyle(color: gris),
            ),
          ],
        ),
      ),
    );
  }
}
