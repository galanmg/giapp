class Planta {
  final int id;
  final String identificador;
  final int nivel;

  Planta({required this.id, required this.identificador, required this.nivel});

  factory Planta.desdeJson(Map<String, dynamic> json) {
    return Planta(
      id: json['id'],
      identificador: json['identificador'],
      nivel: json['nivel'],
    );
  }
}
