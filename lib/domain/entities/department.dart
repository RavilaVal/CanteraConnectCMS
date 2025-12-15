class Department {
  final int id;
  final String nombre;
  final int? liderId;
  final String liderNombre;

  const Department({
    required this.id,
    required this.nombre,
    required this.liderId,
    required this.liderNombre,
  });

  factory Department.fromJson(
    Map<String, dynamic> json, {
    required String liderNombre,
  }) {
    return Department(
      id: json['id'] as int,
      nombre: (json['nombre'] ?? '').toString(),
      liderId: json['lider_id'] as int?,
      liderNombre: liderNombre,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'lider_id': liderId,
    };
  }
}
