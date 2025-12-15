class DiaInhabil {
  final int id;
  final String nombre;
  final DateTime fecha;

  const DiaInhabil({
    required this.id,
    required this.nombre,
    required this.fecha,
  });

  factory DiaInhabil.fromJson(Map<String, dynamic> json) {
    return DiaInhabil(
      id: json['id'] as int,
      nombre: json['nombre'] as String,
      fecha: DateTime.parse(json['fecha'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'fecha': fecha.toIso8601String().split('T')[0],
    };
  }
}
