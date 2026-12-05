import 'package:flutter/material.dart';

// Una sección de la pantalla de inicio: su icono, su nombre y su contenido
class Seccion {
  final IconData icono;
  final String etiqueta;
  final Widget Function() construir;

  const Seccion({
    required this.icono,
    required this.etiqueta,
    required this.construir,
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
    final contenido = KeyedSubtree(
      key: claveContenido,
      child: secciones[indice].construir(),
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
                  onDestinationSelected: alCambiar,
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
            onDestinationSelected: alCambiar,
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
