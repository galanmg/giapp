import 'package:flutter/material.dart';

import '../../modelos/plaza.dart';
import 'estados.dart';

// Desplegable de plazas con su planta, su situación (color) y su ocupación.
// No filtra por capacidad: quien decide si un vehículo cabe es el backend,
// con Plaza.admite(), y si no cabe responde 409 con el motivo.
class SelectorPlaza extends StatelessWidget {
  final List<Plaza> plazas;
  final int? valor;
  final ValueChanged<int?>? alCambiar;
  final String etiqueta;

  const SelectorPlaza({
    super.key,
    required this.plazas,
    required this.valor,
    required this.alCambiar,
    this.etiqueta = 'Plaza',
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: valor,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: etiqueta,
        border: const OutlineInputBorder(),
      ),
      validator: (id) => id == null ? 'Hay que indicar la plaza' : null,
      onChanged: alCambiar,
      items: [
        for (final plaza in plazas)
          DropdownMenuItem(
            value: plaza.id,
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 12,
                  color: colorSituacion(plaza.situacion),
                ),
                const SizedBox(width: 8),
                // Coche o moto: si la plaza no admite coches, que se vea antes
                // de elegirla y no solo por el error del backend
                Icon(
                  plaza.admiteCoche ? Icons.directions_car : Icons.two_wheeler,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${plaza.numero} · ${plaza.planta} · '
                    '${textoSituacion(plaza.situacion)} '
                    '(${plaza.mediasOcupadas}/${plaza.capacidad})'
                    '${plaza.admiteCoche ? '' : ' · solo motos'}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
