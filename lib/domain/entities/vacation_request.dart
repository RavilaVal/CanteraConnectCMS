class VacationRequest {
  final String id;
  final String fecha;
  final String nombre;
  final String correo;
  final String departamento;
  final int cantidadDias;
  final String fechas;
  final String? estado; // 'pendiente', 'aceptada', 'rechazada'
  final bool? aprobacionRh;
  final bool? aprobacionLider;
  final bool? aprobacionPm;
  final String? motivoRechazo;
  final String? motivoRechazoRh;
  final String? motivoRechazoLider;

  const VacationRequest({
    required this.id,
    required this.fecha,
    required this.nombre,
    required this.correo,
    required this.departamento,
    required this.cantidadDias,
    required this.fechas,
    this.estado,
    this.aprobacionRh,
    this.aprobacionLider,
    this.aprobacionPm,
    this.motivoRechazo,
    this.motivoRechazoRh,
    this.motivoRechazoLider,
  });

  factory VacationRequest.fromJson(Map<String, dynamic> json) {
    return VacationRequest(
      id: json['id']?.toString() ?? '',
      fecha: json['fecha']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
      departamento: json['departamento']?.toString() ?? '',
      cantidadDias: json['cantidad_dias'] ?? 0,
      fechas: json['fechas']?.toString() ?? '',
      estado: json['estado']?.toString(),
      aprobacionRh: json['aprobacion_rh'],
      aprobacionLider: json['aprobacion_lider'],
      aprobacionPm: json['aprobacion_pm'],
      motivoRechazo: json['motivo_rechazo']?.toString(),
      motivoRechazoRh: json['motivo_rechazo_rh']?.toString(),
      motivoRechazoLider: json['motivo_rechazo_lider']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fecha': fecha,
      'nombre': nombre,
      'correo': correo,
      'departamento': departamento,
      'cantidad_dias': cantidadDias,
      'fechas': fechas,
      'estado': estado,
      'aprobacion_rh': aprobacionRh,
      'aprobacion_lider': aprobacionLider,
      'aprobacion_pm': aprobacionPm,
      'motivo_rechazo': motivoRechazo,
      'motivo_rechazo_rh': motivoRechazoRh,
      'motivo_rechazo_lider': motivoRechazoLider,
    };
  }

  VacationRequest copyWith({
    String? id,
    String? fecha,
    String? nombre,
    String? correo,
    String? departamento,
    int? cantidadDias,
    String? fechas,
    String? estado,
    bool? aprobacionRh,
    bool? aprobacionLider,
    bool? aprobacionPm,
    String? motivoRechazo,
    String? motivoRechazoRh,
    String? motivoRechazoLider,
  }) {
    return VacationRequest(
      id: id ?? this.id,
      fecha: fecha ?? this.fecha,
      nombre: nombre ?? this.nombre,
      correo: correo ?? this.correo,
      departamento: departamento ?? this.departamento,
      cantidadDias: cantidadDias ?? this.cantidadDias,
      fechas: fechas ?? this.fechas,
      estado: estado ?? this.estado,
      aprobacionRh: aprobacionRh ?? this.aprobacionRh,
      aprobacionLider: aprobacionLider ?? this.aprobacionLider,
      aprobacionPm: aprobacionPm ?? this.aprobacionPm,
      motivoRechazo: motivoRechazo ?? this.motivoRechazo,
      motivoRechazoRh: motivoRechazoRh ?? this.motivoRechazoRh,
      motivoRechazoLider: motivoRechazoLider ?? this.motivoRechazoLider,
    );
  }
}
