import 'package:flutter/material.dart';

import '../modelos/planta.dart';
import '../modelos/plaza.dart';
import '../servicios/api_servicio.dart';
import 'comunes/envio_formulario.dart';
import 'comunes/formularios.dart';

// Diálogos de la sección Plazas: alta y modificación de una plaza (RF-13) y
// alta en lote (RF-14). Reciben las plantas ya cargadas, y al menos una.

// Devuelve la plaza guardada, o null si se cancela
Future<Plaza?> mostrarDialogoPlaza(
  BuildContext context, {
  required List<Planta> plantas,
  Plaza? plaza,
}) {
  return showDialog<Plaza>(
    context: context,
    builder: (_) => _DialogoPlaza(plantas: plantas, plaza: plaza),
  );
}

// Devuelve las plazas creadas, o null si se cancela
Future<List<Plaza>?> mostrarDialogoLote(
  BuildContext context, {
  required List<Planta> plantas,
}) {
  return showDialog<List<Plaza>>(
    context: context,
    builder: (_) => _DialogoLote(plantas: plantas),
  );
}

// ---- Piezas comunes a los dos diálogos ----

Widget _selectorPlanta({
  required List<Planta> plantas,
  required int? valor,
  required ValueChanged<int?> alCambiar,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<int>(
      initialValue: valor,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Planta',
        border: OutlineInputBorder(),
      ),
      items: [
        for (final planta in plantas)
          DropdownMenuItem(
            value: planta.id,
            child: Text(planta.identificador, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: alCambiar,
      validator: (id) => id == null ? 'Elige la planta' : null,
    ),
  );
}

// Mismas reglas que el backend: de 1 a 4, y al menos 2 si admite coche
// (Plaza.configuracionValida)
String? _validarCapacidad(String? texto, {required bool admiteCoche}) {
  final error = validarEntero(
    texto,
    obligatorio: 'Hay que indicar la capacidad de la plaza',
    min: 1,
    max: 4,
    mensajeMin: 'La capacidad mínima es 1',
    mensajeMax: 'La capacidad máxima es 4 medias plazas',
  );
  if (error != null) return error;

  if (admiteCoche && int.parse(texto!.trim()) < 2) {
    return 'Si admite coche, la capacidad mínima es 2';
  }

  return null;
}

Widget _interruptorCoche({
  required bool valor,
  required ValueChanged<bool> alCambiar,
}) {
  return SwitchListTile(
    value: valor,
    onChanged: alCambiar,
    contentPadding: EdgeInsets.zero,
    title: const Text('Admite coche'),
    subtitle: const Text('Si no, solo motos (por ejemplo, por mal acceso)'),
  );
}

const _ayudaCapacidad =
    'En medias plazas, de 1 a 4: un coche ocupa 2 y una moto 1. Una plaza normal tiene 2';

// ---- Una plaza ----

class _DialogoPlaza extends StatefulWidget {
  final List<Planta> plantas;
  final Plaza? plaza;

  const _DialogoPlaza({required this.plantas, required this.plaza});

  @override
  State<_DialogoPlaza> createState() => _DialogoPlazaState();
}

class _DialogoPlazaState extends State<_DialogoPlaza> with EnvioFormulario {
  late final _numero = TextEditingController(text: widget.plaza?.numero);
  late final _capacidad = TextEditingController(
    text: (widget.plaza?.capacidad ?? 2).toString(),
  );
  late bool _admiteCoche = widget.plaza?.admiteCoche ?? true;

  // PlazaRespuesta no trae el id de la planta: se reconoce por su
  // identificador, que es único dentro del aparcamiento
  late int? _plantaId = widget.plaza == null
      ? widget.plantas.first.id
      : widget.plantas
            .where((planta) => planta.identificador == widget.plaza!.planta)
            .firstOrNull
            ?.id;

  @override
  Set<String> get camposDelFormulario => {'numero', 'capacidad'};

  void _guardar() {
    final plaza = widget.plaza;

    enviar(() {
      // Solo se llega aquí si el formulario es válido
      final datos = DatosPlaza(
        numero: _numero.text.trim(),
        capacidad: int.parse(_capacidad.text.trim()),
        admiteCoche: _admiteCoche,
        plantaId: _plantaId!,
      );

      return plaza == null
          ? api.crearPlaza(datos)
          : api.actualizarPlaza(plaza.id, datos);
    });
  }

  @override
  void dispose() {
    _numero.dispose();
    _capacidad.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return dialogoFormulario(
      titulo: widget.plaza == null
          ? 'Nueva plaza'
          : 'Modificar la plaza ${widget.plaza!.numero}',
      alGuardar: _guardar,
      campos: [
        _selectorPlanta(
          plantas: widget.plantas,
          valor: _plantaId,
          alCambiar: (id) => setState(() => _plantaId = id),
        ),
        // Mismas reglas que PlazaPeticion
        CampoTexto(
          controlador: _numero,
          etiqueta: 'Número',
          ayuda: 'Por ejemplo, «S1-07»',
          longitudMaxima: 10,
          validar: (texto) =>
              validarObligatorio(texto, 'El número de la plaza es obligatorio'),
          errorServidor: erroresServidor['numero'],
          alCambiar: () => olvidarErrorServidor('numero'),
        ),
        CampoTexto(
          controlador: _capacidad,
          etiqueta: 'Capacidad',
          ayuda: _ayudaCapacidad,
          teclado: TextInputType.number,
          validar: (texto) =>
              _validarCapacidad(texto, admiteCoche: _admiteCoche),
          errorServidor: erroresServidor['capacidad'],
          alCambiar: () => olvidarErrorServidor('capacidad'),
        ),
        _interruptorCoche(
          valor: _admiteCoche,
          alCambiar: (valor) => setState(() => _admiteCoche = valor),
        ),
      ],
    );
  }
}

// ---- Varias plazas en lote ----

// Como mucho, las mismas que admite el backend en un lote
const _maximoPorLote = 100;

class _DialogoLote extends StatefulWidget {
  final List<Planta> plantas;

  const _DialogoLote({required this.plantas});

  @override
  State<_DialogoLote> createState() => _DialogoLoteState();
}

class _DialogoLoteState extends State<_DialogoLote> with EnvioFormulario {
  final _prefijo = TextEditingController();
  final _inicial = TextEditingController(text: '1');
  final _final = TextEditingController();
  final _capacidad = TextEditingController(text: '2');
  bool _admiteCoche = true;
  late int? _plantaId = widget.plantas.first.id;

  @override
  Set<String> get camposDelFormulario => {
    'prefijo',
    'numeroInicial',
    'numeroFinal',
    'capacidad',
  };

  // Como el backend: el número lleva al menos dos cifras (S1-07)
  String _numeroDePlaza(int numero) {
    return '${_prefijo.text}${numero.toString().padLeft(2, '0')}';
  }

  // Qué plazas se van a crear, o null si el rango todavía no es válido
  String? _vistaPrevia() {
    final inicial = int.tryParse(_inicial.text.trim());
    final numeroFinal = int.tryParse(_final.text.trim());

    if (inicial == null || numeroFinal == null || numeroFinal < inicial) {
      return null;
    }

    final cantidad = numeroFinal - inicial + 1;
    if (cantidad == 1) return 'Se creará la plaza ${_numeroDePlaza(inicial)}';

    return 'Se crearán $cantidad plazas: de ${_numeroDePlaza(inicial)} '
        'a ${_numeroDePlaza(numeroFinal)}';
  }

  String? _validarFinal(String? texto) {
    final error = validarEntero(
      texto,
      obligatorio: 'El número final es obligatorio',
      min: 0,
      mensajeMin: 'El número final no puede ser negativo',
    );
    if (error != null) return error;

    final inicial = int.tryParse(_inicial.text.trim());
    if (inicial == null) return null;

    final numeroFinal = int.parse(texto!.trim());
    if (numeroFinal < inicial) {
      return 'El número final no puede ser menor que el inicial';
    }
    if (numeroFinal - inicial + 1 > _maximoPorLote) {
      return 'Como mucho se crean $_maximoPorLote plazas por lote';
    }

    return null;
  }

  void _guardar() {
    enviar(
      () => api.crearPlazasEnLote(
        plantaId: _plantaId!,
        // Sin trim: el prefijo puede llevar el separador que quiera el gestor
        prefijo: _prefijo.text,
        numeroInicial: int.parse(_inicial.text.trim()),
        numeroFinal: int.parse(_final.text.trim()),
        capacidad: int.parse(_capacidad.text.trim()),
        admiteCoche: _admiteCoche,
      ),
    );
  }

  @override
  void dispose() {
    _prefijo.dispose();
    _inicial.dispose();
    _final.dispose();
    _capacidad.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vistaPrevia = _vistaPrevia();

    return dialogoFormulario(
      titulo: 'Varias plazas en lote',
      textoGuardar: 'Crear',
      alGuardar: _guardar,
      campos: [
        _selectorPlanta(
          plantas: widget.plantas,
          valor: _plantaId,
          alCambiar: (id) => setState(() => _plantaId = id),
        ),
        // Mismas reglas que PlazaLotePeticion. Al cambiar el prefijo o el
        // rango se repinta la vista previa.
        CampoTexto(
          controlador: _prefijo,
          etiqueta: 'Prefijo (opcional)',
          ayuda: 'Con el separador incluido: con «S1-» y el 7 sale «S1-07»',
          longitudMaxima: 8,
          errorServidor: erroresServidor['prefijo'],
          alCambiar: () {
            olvidarErrorServidor('prefijo');
            setState(() {});
          },
        ),
        CampoTexto(
          controlador: _inicial,
          etiqueta: 'Desde el número',
          teclado: TextInputType.number,
          validar: (texto) => validarEntero(
            texto,
            obligatorio: 'El número inicial es obligatorio',
            min: 0,
            mensajeMin: 'El número inicial no puede ser negativo',
          ),
          errorServidor: erroresServidor['numeroInicial'],
          alCambiar: () {
            olvidarErrorServidor('numeroInicial');
            setState(() {});
          },
        ),
        CampoTexto(
          controlador: _final,
          etiqueta: 'Hasta el número',
          teclado: TextInputType.number,
          validar: _validarFinal,
          errorServidor: erroresServidor['numeroFinal'],
          alCambiar: () {
            olvidarErrorServidor('numeroFinal');
            setState(() {});
          },
        ),
        CampoTexto(
          controlador: _capacidad,
          etiqueta: 'Capacidad de cada plaza',
          ayuda: _ayudaCapacidad,
          teclado: TextInputType.number,
          validar: (texto) =>
              _validarCapacidad(texto, admiteCoche: _admiteCoche),
          errorServidor: erroresServidor['capacidad'],
          alCambiar: () => olvidarErrorServidor('capacidad'),
        ),
        _interruptorCoche(
          valor: _admiteCoche,
          alCambiar: (valor) => setState(() => _admiteCoche = valor),
        ),
        if (vistaPrevia != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(
              vistaPrevia,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
      ],
    );
  }
}
