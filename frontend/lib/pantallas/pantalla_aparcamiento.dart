import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../modelos/planta.dart';
import '../servicios/api_servicio.dart';
import 'comunes/confirmar.dart';
import 'comunes/dialogo_aparcamiento.dart';
import 'comunes/envio_formulario.dart';
import 'comunes/formularios.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';

// Sección Aparcamiento del inicio del gestor: los datos del aparcamiento
// elegido (RF-10, RF-11) y sus plantas (RF-12).
class PantallaAparcamiento extends StatefulWidget {
  // El aparcamiento con el que trabaja, que le pasa el inicio del gestor
  final Aparcamiento aparcamiento;

  // Avisa al inicio de que la lista de aparcamientos ha cambiado, para que la
  // vuelva a pedir. Si se pasa un aparcamiento, se elige ese (el recién creado).
  final void Function(Aparcamiento? elegir) alCambiarAparcamientos;

  const PantallaAparcamiento({
    super.key,
    required this.aparcamiento,
    required this.alCambiarAparcamientos,
  });

  @override
  State<PantallaAparcamiento> createState() => _PantallaAparcamientoState();
}

class _PantallaAparcamientoState extends State<PantallaAparcamiento> {
  late Future<List<Planta>> _plantas = _cargarPlantas();

  // Mientras se borra algo, los botones de borrar y modificar se desactivan
  bool _ocupado = false;

  Future<List<Planta>> _cargarPlantas() {
    return api.obtenerPlantas(aparcamientoId: widget.aparcamiento.id);
  }

  Future<void> _recargarPlantas() async {
    final nuevas = _cargarPlantas();
    setState(() {
      _plantas = nuevas;
    });
    await nuevas.then((_) {}, onError: (_) {});
  }

  // ---- Aparcamiento ----

  Future<void> _modificar() async {
    final guardado = await mostrarDialogoAparcamiento(
      context,
      aparcamiento: widget.aparcamiento,
    );

    if (guardado == null || !mounted) return;
    widget.alCambiarAparcamientos(null);
    mostrarAviso(context, 'Aparcamiento modificado');
  }

  Future<void> _nuevo() async {
    final creado = await mostrarDialogoAparcamiento(context);

    if (creado == null || !mounted) return;
    widget.alCambiarAparcamientos(creado);
    mostrarAviso(
      context,
      'Aparcamiento ${creado.nombre} creado. Ahora trabajas con él',
    );
  }

  Future<void> _eliminar() async {
    final aparcamiento = widget.aparcamiento;

    final confirmado = await confirmar(
      context,
      titulo: '¿Eliminar el aparcamiento ${aparcamiento.nombre}?',
      texto:
          'Solo se puede eliminar si está vacío: sin plantas, clientes, '
          'tarifas ni promociones.',
      textoConfirmar: 'Eliminar',
    );

    if (!confirmado || !mounted) return;
    setState(() => _ocupado = true);

    try {
      await api.eliminarAparcamiento(aparcamiento.id);
      if (!mounted) return;
      widget.alCambiarAparcamientos(null);
      mostrarAviso(context, 'Aparcamiento ${aparcamiento.nombre} eliminado');
    } catch (e) {
      if (mounted) {
        await mostrarErrorEnDialogo(
          context,
          e,
          titulo: 'No se ha podido eliminar el aparcamiento',
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  // ---- Plantas ----

  Future<void> _abrirDialogoPlanta([Planta? planta]) async {
    final guardada = await showDialog<Planta>(
      context: context,
      builder: (_) => _DialogoPlanta(
        aparcamientoId: widget.aparcamiento.id,
        planta: planta,
      ),
    );

    if (guardada == null || !mounted) return;
    _recargarPlantas();
    mostrarAviso(
      context,
      planta == null
          ? 'Planta ${guardada.identificador} creada'
          : 'Planta ${guardada.identificador} modificada',
    );
  }

  Future<void> _eliminarPlanta(Planta planta) async {
    final confirmado = await confirmar(
      context,
      titulo: '¿Eliminar la planta ${planta.identificador}?',
      texto: 'Solo se puede eliminar si no tiene plazas.',
      textoConfirmar: 'Eliminar',
    );

    if (!confirmado || !mounted) return;
    setState(() => _ocupado = true);

    try {
      await api.eliminarPlanta(planta.id);
      if (!mounted) return;
      _recargarPlantas();
      mostrarAviso(context, 'Planta ${planta.identificador} eliminada');
    } catch (e) {
      if (mounted) {
        await mostrarErrorEnDialogo(
          context,
          e,
          titulo: 'No se ha podido eliminar la planta',
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _recargarPlantas,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _tarjetaDatos(),
                  const SizedBox(height: 24),
                  _tituloApartado(
                    'Plantas',
                    textoBoton: 'Añadir planta',
                    alPulsar: () => _abrirDialogoPlanta(),
                  ),
                  _listaPlantas(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaDatos() {
    final aparcamiento = widget.aparcamiento;
    final textos = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(aparcamiento.nombre, style: textos.titleLarge),
            const SizedBox(height: 4),
            Text('${aparcamiento.direccion} · ${aparcamiento.ciudad}'),
            const SizedBox(height: 12),
            // Wrap: en un móvil estrecho, los botones bajan de línea
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _ocupado ? null : _modificar,
                  icon: const Icon(Icons.edit),
                  label: const Text('Modificar'),
                ),
                OutlinedButton.icon(
                  onPressed: _ocupado ? null : _eliminar,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Eliminar'),
                ),
                TextButton.icon(
                  onPressed: _ocupado ? null : _nuevo,
                  icon: const Icon(Icons.add_business),
                  label: const Text('Nuevo aparcamiento'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tituloApartado(
    String titulo, {
    required String textoBoton,
    required VoidCallback alPulsar,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          TextButton.icon(
            onPressed: alPulsar,
            icon: const Icon(Icons.add),
            label: Text(textoBoton),
          ),
        ],
      ),
    );
  }

  Widget _listaPlantas() {
    return FutureBuilder<List<Planta>>(
      future: _plantas,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return VistaError(
            error: snapshot.error,
            alReintentar: _recargarPlantas,
          );
        }

        final plantas = snapshot.data ?? [];

        if (plantas.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Este aparcamiento todavía no tiene plantas. Añade una para '
              'poder crear sus plazas.',
              textAlign: TextAlign.center,
            ),
          );
        }

        return Card(
          child: Column(
            children: [
              for (final planta in plantas)
                ListTile(
                  leading: const Icon(Icons.layers),
                  title: Text(planta.identificador),
                  subtitle: Text('Nivel ${planta.nivel}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: _ocupado
                            ? null
                            : () => _abrirDialogoPlanta(planta),
                        icon: const Icon(Icons.edit),
                        tooltip: 'Modificar',
                      ),
                      IconButton(
                        onPressed: _ocupado
                            ? null
                            : () => _eliminarPlanta(planta),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Eliminar',
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// Alta o modificación de una planta (RF-12). Devuelve la planta guardada, o
// null si se cancela.
class _DialogoPlanta extends StatefulWidget {
  final int aparcamientoId;
  final Planta? planta;

  const _DialogoPlanta({required this.aparcamientoId, required this.planta});

  @override
  State<_DialogoPlanta> createState() => _DialogoPlantaState();
}

class _DialogoPlantaState extends State<_DialogoPlanta> with EnvioFormulario {
  late final _identificador = TextEditingController(
    text: widget.planta?.identificador,
  );
  late final _nivel = TextEditingController(
    text: widget.planta?.nivel.toString(),
  );

  @override
  Set<String> get camposDelFormulario => {'identificador', 'nivel'};

  void _guardar() {
    final planta = widget.planta;
    final identificador = _identificador.text.trim();

    enviar(() {
      // Solo se llega aquí si el formulario es válido
      final nivel = int.parse(_nivel.text.trim());

      return planta == null
          ? api.crearPlanta(
              aparcamientoId: widget.aparcamientoId,
              identificador: identificador,
              nivel: nivel,
            )
          : api.actualizarPlanta(
              planta.id,
              aparcamientoId: widget.aparcamientoId,
              identificador: identificador,
              nivel: nivel,
            );
    });
  }

  @override
  void dispose() {
    _identificador.dispose();
    _nivel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return dialogoFormulario(
      titulo: widget.planta == null ? 'Nueva planta' : 'Modificar planta',
      alGuardar: _guardar,
      campos: [
        // Mismas reglas que PlantaPeticion
        CampoTexto(
          controlador: _identificador,
          etiqueta: 'Identificador',
          ayuda: 'Por ejemplo, «Sótano 1» o «Planta baja»',
          longitudMaxima: 20,
          validar: (texto) => validarObligatorio(
            texto,
            'El identificador de la planta es obligatorio',
          ),
          errorServidor: erroresServidor['identificador'],
          alCambiar: () => olvidarErrorServidor('identificador'),
        ),
        CampoTexto(
          controlador: _nivel,
          etiqueta: 'Nivel',
          ayuda:
              'Ordena las plantas: -1 para el primer sótano, 0 para la '
              'planta baja',
          teclado: const TextInputType.numberWithOptions(signed: true),
          validar: (texto) => validarEntero(
            texto,
            obligatorio: 'Hay que indicar el nivel de la planta',
          ),
          errorServidor: erroresServidor['nivel'],
          alCambiar: () => olvidarErrorServidor('nivel'),
          alEnviar: _guardar,
        ),
      ],
    );
  }
}
