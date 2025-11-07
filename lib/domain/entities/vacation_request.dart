class VacationRequest {
  final String id;
  final String fecha;
  final String nombre;
  final String correo;
  final int cantidadDias;
  final String fechas;
  final String? estado; // 'pendiente', 'aceptada', 'rechazada'

  const VacationRequest({
    required this.id,
    required this.fecha,
    required this.nombre,
    required this.correo,
    required this.cantidadDias,
    required this.fechas,
    this.estado,
  });

  factory VacationRequest.fromJson(Map<String, dynamic> json) {
    return VacationRequest(
      id: json['id']?.toString() ?? '',
      fecha: json['fecha']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
      cantidadDias: json['cantidad_dias'] ?? 0,
      fechas: json['fechas']?.toString() ?? '',
      estado: json['estado']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fecha': fecha,
      'nombre': nombre,
      'correo': correo,
      'cantidad_dias': cantidadDias,
      'fechas': fechas,
      'estado': estado,
    };
  }

  VacationRequest copyWith({
    String? id,
    String? fecha,
    String? nombre,
    String? correo,
    int? cantidadDias,
    String? fechas,
    String? estado,
  }) {
    return VacationRequest(
      id: id ?? this.id,
      fecha: fecha ?? this.fecha,
      nombre: nombre ?? this.nombre,
      correo: correo ?? this.correo,
      cantidadDias: cantidadDias ?? this.cantidadDias,
      fechas: fechas ?? this.fechas,
      estado: estado ?? this.estado,
    );
  }
}
