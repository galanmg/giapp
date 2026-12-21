import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../servicios/api_servicio.dart';
import 'comunes/dialogo_aparcamiento.dart';
import 'comunes/mensajes.dart';
import 'comunes/navegacion_adaptable.dart';
import 'comunes/sesion.dart';
import 'comunes/vista_error.dart';
import 'pantalla_aparcamiento.dart';
import 'pantalla_clientes.dart';
import 'pantalla_contratos.dart';
import 'pantalla_plazas.dart';
import 'pantalla_perfil.dart';
import 'pantalla_recibos.dart';

// Inicio del gestor. Primero carga sus aparcamientos: todas las secciones
// trabajan sobre el que esté elegido (api.aparcamientoActual). Sin ninguno,
// ofrece dar de alta el primero.
class PantallaInicioGestor extends StatefulWidget {
  const PantallaInicioGestor({super.key});

  @override
  State<PantallaInicioGestor> createState() => _PantallaInicioGestorState();
}

// Posición de la sección Aparcamiento en la lista de secciones
const _seccionAparcamiento = 4;

class _PantallaInicioGestorState extends State<PantallaInicioGestor> {
  late Future<List<Aparcamiento>> _aparcamientos = api.obtenerAparcamientos();
  int _indice = 0;

  void _recargar() {
    // Con llaves: con una flecha, la asignación devolvería el Future y
    // setState lo rechaza (no puede recibir trabajo asíncrono)
    setState(() {
      _aparcamientos = api.obtenerAparcamientos();
    });
  }

  void _elegir(Aparcamiento aparcamiento) {
    setState(() => api.aparcamientoActual = aparcamiento);
  }

  // La sección Aparcamiento ha creado, modificado o eliminado uno: se vuelven
  // a pedir. Si se pasa uno, se elige ese.
  void _alCambiarAparcamientos(Aparcamiento? elegir) {
    if (elegir != null) api.aparcamientoActual = elegir;
    _recargar();
  }

  Future<void> _crearPrimero() async {
    final creado = await mostrarDialogoAparcamiento(context);

    if (creado == null || !mounted) return;
    // Un aparcamiento nuevo no tiene plantas: se abre la sección donde se crean
    _indice = _seccionAparcamiento;
    _alCambiarAparcamientos(creado);
    mostrarAviso(
      context,
      'Aparcamiento ${creado.nombre} creado. Añade sus plantas y después, en '
      'Plazas, sus plazas',
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Aparcamiento>>(
      future: _aparcamientos,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: _barraSuperior(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: _barraSuperior(),
            body: VistaError(error: snapshot.error, alReintentar: _recargar),
          );
        }

        final aparcamientos = snapshot.data ?? [];

        // Se lee una sola vez y se pasa a las secciones: así ninguna lo vuelve a
        // leer después de cerrar la sesión, cuando ya es null
        final actual = api.aparcamientoActual;

        if (aparcamientos.isEmpty || actual == null) {
          return Scaffold(
            appBar: _barraSuperior(),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Todavía no tienes ningún aparcamiento dado de alta',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _crearPrimero,
                      icon: const Icon(Icons.add_business),
                      label: const Text('Dar de alta un aparcamiento'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return NavegacionAdaptable(
          contexto: actual.nombre,
          // Con un solo aparcamiento no hay nada que elegir
          selector: aparcamientos.length > 1
              ? (sobreAzul) =>
                    _selectorAparcamiento(aparcamientos, actual, sobreAzul)
              : null,
          // Al volver del perfil se repinta, por si ha cambiado el nombre
          alVolverDelPerfil: () => setState(() {}),
          indice: _indice,
          alCambiar: (indice) => setState(() => _indice = indice),
          // Al cambiar de aparcamiento, la sección se crea de nuevo y recarga
          claveContenido: ValueKey(actual.id),
          secciones: [
            Seccion(
              icono: Icons.grid_view,
              etiqueta: 'Plazas',
              conBotonFlotante: true,
              construir: () => PantallaPlazas(aparcamiento: actual),
            ),
            Seccion(
              icono: Icons.people,
              etiqueta: 'Clientes',
              conBotonFlotante: true,
              construir: () => PantallaClientes(aparcamiento: actual),
            ),
            Seccion(
              icono: Icons.description,
              etiqueta: 'Contratos',
              conBotonFlotante: true,
              construir: () => PantallaContratos(aparcamiento: actual),
            ),
            Seccion(
              icono: Icons.receipt_long,
              etiqueta: 'Recibos',
              construir: () => PantallaRecibos(aparcamiento: actual),
            ),
            Seccion(
              icono: Icons.local_parking,
              etiqueta: 'Aparcamiento',
              // «Aparcamiento» no cabe en la barra inferior a 360 px
              etiquetaCorta: 'Parking',
              construir: () => PantallaAparcamiento(
                aparcamiento: actual,
                alCambiarAparcamientos: _alCambiarAparcamientos,
              ),
            ),
          ],
        );
      },
    );
  }

  // Mientras carga, si hay un error o si aún no tiene aparcamientos
  PreferredSizeWidget _barraSuperior() {
    return AppBar(
      title: const Text('GIAPP'),
      actions: [
        BotonPerfil(alVolver: () => setState(() {})),
        const BotonCerrarSesion(),
      ],
    );
  }

  // En el móvil, un icono en la barra azul que abre la lista (el nombre ya
  // sale bajo el título); en escritorio, un desplegable en la cabecera
  Widget _selectorAparcamiento(
    List<Aparcamiento> aparcamientos,
    Aparcamiento actual,
    bool sobreAzul,
  ) {
    void elegir(int? id) => _elegir(
      aparcamientos.firstWhere((aparcamiento) => aparcamiento.id == id),
    );

    if (sobreAzul) {
      return PopupMenuButton<int>(
        icon: const Icon(Icons.swap_horiz),
        tooltip: 'Cambiar de aparcamiento',
        initialValue: actual.id,
        onSelected: elegir,
        itemBuilder: (_) => [
          for (final aparcamiento in aparcamientos)
            PopupMenuItem(
              value: aparcamiento.id,
              child: Text(aparcamiento.nombre),
            ),
        ],
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: DropdownButtonFormField<int>(
        // Con la clave se rehace al elegir otro: initialValue solo se lee al crearlo
        key: ValueKey(actual.id),
        initialValue: actual.id,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Aparcamiento',
          isDense: true,
        ),
        onChanged: elegir,
        items: [
          for (final aparcamiento in aparcamientos)
            DropdownMenuItem(
              value: aparcamiento.id,
              child: Text(aparcamiento.nombre, overflow: TextOverflow.ellipsis),
            ),
        ],
      ),
    );
  }
}
