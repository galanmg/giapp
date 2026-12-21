import 'package:flutter/material.dart';

import '../../servicios/api_servicio.dart';
import '../../tema.dart';
import '../pantalla_perfil.dart';
import 'sesion.dart';

// Una sección de la pantalla de inicio: su icono, su nombre y su contenido
class Seccion {
  final IconData icono;
  final String etiqueta;

  // Nombre para la barra inferior del móvil, si el normal no cabe a 360 px
  // («Parking» en lugar de «Aparcamiento»)
  final String? etiquetaCorta;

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
    this.etiquetaCorta,
    this.conBotonFlotante = false,
  });
}

// Navegación entre secciones que se adapta al ancho (RNF-08), con el aspecto
// de los wireframes:
// - Móvil: barra azul con el nombre de la sección y barra de secciones abajo.
// - Desde 800 px: panel lateral azul con la marca, las secciones y la sesión,
//   y una cabecera con el título de la sección.
class NavegacionAdaptable extends StatelessWidget {
  static const double anchoMenuLateral = 800;

  final List<Seccion> secciones;
  final int indice;
  final ValueChanged<int> alCambiar;

  // Dónde se está: el aparcamiento del gestor. Sale con el título
  final String? contexto;

  // El selector de aparcamiento del gestor, si tiene varios. Recibe si va
  // sobre la barra azul del móvil, para elegir sus colores.
  final Widget Function(bool sobreAzul)? selector;

  // Al volver del perfil, por si ha cambiado el nombre del usuario
  final VoidCallback? alVolverDelPerfil;

  // Si cambia, la sección actual se crea de nuevo y vuelve a cargar sus datos
  // (por ejemplo, al elegir otro aparcamiento)
  final Key? claveContenido;

  const NavegacionAdaptable({
    super.key,
    required this.secciones,
    required this.indice,
    required this.alCambiar,
    this.contexto,
    this.selector,
    this.alVolverDelPerfil,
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
        if (restricciones.maxWidth >= anchoMenuLateral) {
          return Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PanelLateral(
                  secciones: secciones,
                  indice: indice,
                  alCambiar: cambiar,
                  alVolverDelPerfil: alVolverDelPerfil,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _cabecera(context, seccion),
                      Expanded(child: contenido),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: _tituloMovil(seccion),
            actions: [
              ?selector?.call(true),
              BotonPerfil(alVolver: alVolverDelPerfil),
              const BotonCerrarSesion(),
            ],
          ),
          body: contenido,
          bottomNavigationBar: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: ColoresGiapp.borde)),
            ),
            child: NavigationBar(
              selectedIndex: indice,
              onDestinationSelected: cambiar,
              destinations: [
                for (final seccion in secciones)
                  NavigationDestination(
                    icon: Icon(seccion.icono),
                    label: seccion.etiquetaCorta ?? seccion.etiqueta,
                    tooltip: seccion.etiqueta,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Título de la sección y, debajo y más pequeño, el aparcamiento
  Widget _tituloMovil(Seccion seccion) {
    final contexto = this.contexto;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(seccion.etiqueta),
        if (contexto != null)
          Text(
            contexto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: fuenteTexto,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: ColoresGiapp.linea,
            ),
          ),
      ],
    );
  }

  // La cabecera de los wireframes: dónde se está, en pequeño, y el título
  Widget _cabecera(BuildContext context, Seccion seccion) {
    final textos = Theme.of(context).textTheme;
    final contexto = this.contexto;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (contexto != null)
                  Text(
                    contexto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: ColoresGiapp.gris),
                  ),
                Text(seccion.etiqueta, style: textos.headlineMedium),
              ],
            ),
          ),
          ?selector?.call(false),
        ],
      ),
    );
  }
}

// El menú lateral azul de los wireframes: la marca arriba, las secciones con
// la activa marcada en amarillo, y abajo quién ha entrado, su perfil y salir
class PanelLateral extends StatelessWidget {
  static const double ancho = 232;

  // Texto claro sobre el azul, algo apagado: lo no seleccionado
  static const _tenue = Color(0xC7F2F4F0);

  final List<Seccion> secciones;
  final int indice;
  final ValueChanged<int> alCambiar;
  final VoidCallback? alVolverDelPerfil;

  const PanelLateral({
    super.key,
    required this.secciones,
    required this.indice,
    required this.alCambiar,
    this.alVolverDelPerfil,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ancho,
      color: ColoresGiapp.azul,
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 26),
            child: Align(alignment: Alignment.centerLeft, child: MarcaGiapp()),
          ),
          for (final (i, seccion) in secciones.indexed)
            _opcion(seccion, i == indice, () => alCambiar(i)),
          const Spacer(),
          const Divider(color: Color(0x24FFFFFF), height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  api.nombre ?? '',
                  style: const TextStyle(color: _tenue, fontSize: 15),
                ),
                const SizedBox(height: 4),
                _enlace(Icons.account_circle_outlined, 'Mi perfil', () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PantallaPerfil()),
                  );
                  alVolverDelPerfil?.call();
                }),
                _enlace(
                  Icons.logout,
                  'Cerrar sesión',
                  () => cerrarSesionYSalir(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcion(Seccion seccion, bool activa, VoidCallback alPulsar) {
    final color = activa ? ColoresGiapp.linea : _tenue;

    return Material(
      color: activa ? const Color(0x1CFFFFFF) : Colors.transparent,
      child: InkWell(
        onTap: alPulsar,
        child: Container(
          padding: const EdgeInsets.fromLTRB(17, 11, 20, 11),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                width: 3,
                color: activa ? ColoresGiapp.amarillo : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(seccion.icono, size: 20, color: color),
              const SizedBox(width: 12),
              // Con la letra del sistema aumentada, un nombre largo se recorta
              // en lugar de salirse del panel
              Expanded(
                child: Text(
                  seccion.etiqueta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: activa ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _enlace(IconData icono, String texto, VoidCallback alPulsar) {
    return TextButton.icon(
      onPressed: alPulsar,
      style: TextButton.styleFrom(
        foregroundColor: _tenue,
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
      ),
      icon: Icon(icono, size: 18),
      label: Text(texto),
    );
  }
}

// La marca de los wireframes: la «P» en un cuadrado y GIAPP. Clara sobre el
// azul del panel lateral; azul sobre el fondo papel (pantalla de acceso).
class MarcaGiapp extends StatelessWidget {
  final bool sobreAzul;
  final double escala;

  const MarcaGiapp({super.key, this.sobreAzul = true, this.escala = 1});

  @override
  Widget build(BuildContext context) {
    final primerPlano = sobreAzul ? ColoresGiapp.linea : ColoresGiapp.azul;
    final fondo = sobreAzul ? ColoresGiapp.azul : ColoresGiapp.linea;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34 * escala,
          height: 34 * escala,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primerPlano,
            borderRadius: BorderRadius.circular(5 * escala),
          ),
          child: Text(
            'P',
            style: TextStyle(
              fontFamily: fuenteTitulos,
              fontWeight: FontWeight.w700,
              fontSize: 25 * escala,
              height: 1,
              color: fondo,
            ),
          ),
        ),
        SizedBox(width: 11 * escala),
        Text(
          'GIAPP',
          style: TextStyle(
            fontFamily: fuenteTitulos,
            fontWeight: FontWeight.w700,
            fontSize: 22 * escala,
            letterSpacing: 0.9 * escala,
            color: primerPlano,
          ),
        ),
      ],
    );
  }
}
