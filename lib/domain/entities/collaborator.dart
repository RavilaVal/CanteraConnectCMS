class Collaborator {
  final int id;
  final String nombre;
  final int? departamentoId;
  final String departamentoNombre;
  final String correo;
  final DateTime? fechaIngreso;
  final int? diasVacacionesRestantes;
  final String telefono;
  final DateTime? fechaNacimiento;
  final String tipoContrato;
  final String puesto;
  final String ubicacion;
  final String direccion;
  final String cp;
  final String numeroSeguroSocial;
  final String rfc;
  final String curp;
  final String estadoCivil;

  const Collaborator({
    required this.id,
    required this.nombre,
    required this.departamentoId,
    required this.departamentoNombre,
    required this.correo,
    required this.fechaIngreso,
    required this.diasVacacionesRestantes,
    required this.telefono,
    required this.fechaNacimiento,
    required this.tipoContrato,
    required this.puesto,
    required this.ubicacion,
    required this.direccion,
    required this.cp,
    required this.numeroSeguroSocial,
    required this.rfc,
    required this.curp,
    required this.estadoCivil,
  });

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      if (value.trim().isEmpty) return null;
      return DateTime.tryParse(value);
    }
    return null;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  factory Collaborator.fromJson(
    Map<String, dynamic> json, {
    required String departamentoNombre,
  }) {
    final id = _parseInt(json['id']) ?? 0;
    final departamentoId = _parseInt(json['departamento_id'] ?? json['departamentoId']);

    return Collaborator(
      id: id,
      nombre: (json['nombre'] ?? '').toString(),
      departamentoId: departamentoId,
      departamentoNombre: departamentoNombre,
      correo: (json['correo'] ?? '').toString(),
      fechaIngreso: _parseDate(json['fecha_ingreso'] ?? json['fechaIngreso']),
      diasVacacionesRestantes: _parseInt(json['dias_vacaciones_restantes'] ?? json['diasVacacionesRestantes']),
      telefono: (json['telefono'] ?? '').toString(),
      fechaNacimiento: _parseDate(json['fecha_nacimiento'] ?? json['fechaNacimiento']),
      tipoContrato: (json['tipo_contrato'] ?? json['tipoContrato'] ?? '').toString(),
      puesto: (json['puesto'] ?? '').toString(),
      ubicacion: (json['ubicacion'] ?? '').toString(),
      direccion: (json['direccion'] ?? '').toString(),
      cp: (json['cp'] ?? '').toString(),
      numeroSeguroSocial: (json['numero_seguro_social'] ?? json['numeroSeguroSocial'] ?? '').toString(),
      rfc: (json['rfc'] ?? '').toString(),
      curp: (json['curp'] ?? '').toString(),
      estadoCivil: (json['estado_civil'] ?? json['estadoCivil'] ?? '').toString(),
    );
  }

  static String? _toDateString(DateTime? date) {
    if (date == null) return null;
    final yyyy = date.year.toString().padLeft(4, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'departamento_id': departamentoId,
      'correo': correo,
      'fecha_ingreso': _toDateString(fechaIngreso),
      'dias_vacaciones_restantes': diasVacacionesRestantes,
      'telefono': telefono,
      'fecha_nacimiento': _toDateString(fechaNacimiento),
      'tipo_contrato': tipoContrato,
      'puesto': puesto,
      'ubicacion': ubicacion,
      'direccion': direccion,
      'cp': cp,
      'numero_seguro_social': numeroSeguroSocial,
      'rfc': rfc,
      'curp': curp,
      'estado_civil': estadoCivil,
    };
  }

  Collaborator copyWith({
    int? id,
    String? nombre,
    int? departamentoId,
    String? departamentoNombre,
    String? correo,
    DateTime? fechaIngreso,
    int? diasVacacionesRestantes,
    String? telefono,
    DateTime? fechaNacimiento,
    String? tipoContrato,
    String? puesto,
    String? ubicacion,
    String? direccion,
    String? cp,
    String? numeroSeguroSocial,
    String? rfc,
    String? curp,
    String? estadoCivil,
  }) {
    return Collaborator(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      departamentoId: departamentoId ?? this.departamentoId,
      departamentoNombre: departamentoNombre ?? this.departamentoNombre,
      correo: correo ?? this.correo,
      fechaIngreso: fechaIngreso ?? this.fechaIngreso,
      diasVacacionesRestantes: diasVacacionesRestantes ?? this.diasVacacionesRestantes,
      telefono: telefono ?? this.telefono,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      tipoContrato: tipoContrato ?? this.tipoContrato,
      puesto: puesto ?? this.puesto,
      ubicacion: ubicacion ?? this.ubicacion,
      direccion: direccion ?? this.direccion,
      cp: cp ?? this.cp,
      numeroSeguroSocial: numeroSeguroSocial ?? this.numeroSeguroSocial,
      rfc: rfc ?? this.rfc,
      curp: curp ?? this.curp,
      estadoCivil: estadoCivil ?? this.estadoCivil,
    );
  }
}
