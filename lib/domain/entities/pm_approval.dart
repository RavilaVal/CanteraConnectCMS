class PmApproval {
  final int solicitudId;
  final int pmId;
  final bool aprobada;
  final String? motivoRechazo;
  final String pmNombre;

  const PmApproval({
    required this.solicitudId,
    required this.pmId,
    required this.aprobada,
    this.motivoRechazo,
    required this.pmNombre,
  });

  factory PmApproval.fromJson(Map<String, dynamic> json) {
    return PmApproval(
      solicitudId: json['solicitud_id'] ?? 0,
      pmId: json['pm_id'] ?? 0,
      aprobada: json['aprobada'] ?? false,
      motivoRechazo: json['motivo_rechazo']?.toString(),
      pmNombre: json['pm_nombre']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'solicitud_id': solicitudId,
      'pm_id': pmId,
      'aprobada': aprobada,
      'motivo_rechazo': motivoRechazo,
      'pm_nombre': pmNombre,
    };
  }
}
