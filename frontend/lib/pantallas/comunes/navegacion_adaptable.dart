import 'package:flutter/material.dart';

// Una sección de la pantalla de inicio: su icono, su nombre y su contenido
class Seccion {
  final IconData icono;
  final String etiqueta;
  final Widget Function() construir;

  // true si la sección tiene su propio Scaffold con un botón flotante. Flutter
  // muestra los avisos (SnackBar) solo en el Scaffold de fuera, el de la
  // pantalla de inicio, y el aviso tapaba el botón flotante durante 4 segundos.
  // Con su propio ScaffoldMessenger, los avisos de la sección salen en su
  // Scaffold, que sube el botón por encima del aviso.
  final bool conBotonFlotante;

  const Seccion({
    required this.icono,
    required this.etiqueta,
    required this.construir,
    this.conBotonFlotante = false,
  });
}

// Navegación entre secciones que se adapta al ancho (RNF-08): barra abajo en
// pantallas estrechas (móvil) y menú lateral a partir de 800 px (tableta y
// escritorio)
class NavegacionAdaptable extends StatelessWidget {
  static const double anchoMenuLateral = 800;

  final PreferredSizeWidget barraSuperior;
  final List<Seccion> secciones;
  final int indice;
  final ValueChanged<int> alCambiar;

  // Si cambia, la sección actual se crea de nuevo y vuelve a cargar sus datos
  // (por ejemplo, al elegir otro aparcamiento)
  final Key? claveContenido;

  const NavegacionAdaptable({
    super.key,
    required this.barraSuperior,
    required this.secciones,
    required this.indice,
    required this.alCambiar,
    this.claveContenido,
  });

  @override
  Widget build(BuildContext context) {
    // El aviso de la sección anterior ya no viene a cuento en la nueva, y podría
    // tapar su botón flotante
    void cambiar(int nuevo) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      alCambiar(nuevo);
    }

    final seccion = secciones[indice];
    final contenido = KeyedSubtree(
      key: claveContenido,
      child: seccion.conBotonFlotante
          ? ScaffoldMessenger(child: seccion.construir())
          : seccion.construir(),
    );

    return LayoutBuilder(
      builder: (context, restricciones) {
        final ancha = restricciones.maxWidth >= anchoMenuLateral;

        if (ancha) {
          return Scaffold(
            appBar: barraSuperior,
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: indice,
                  onDestinationSelected: cambiar,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final seccion in secciones)
                      NavigationRailDestination(
                        icon: Icon(seccion.icono),
                        label: Text(seccion.etiqueta),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: contenido),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: barraSuperior,
          body: contenido,
          bottomNavigationBar: NavigationBar(
            selectedIndex: indice,
            onDestinationSelected: cambiar,
            destinations: [
              for (final seccion in secciones)
                NavigationDestination(
                  icon: Icon(seccion.icono),
                  label: seccion.etiqueta,
                ),
            ],
          ),
        );
      },
    );
  }
}
