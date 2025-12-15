class ProjectMember {
  final int id;
  final int proyectoId;
  final int colaboradorId;
  final String colaboradorNombre;
  final String rolEnProyecto;
  final DateTime? fechaAsignacion;

  const ProjectMember({
    required this.id,
    required this.proyectoId,
    required this.colaboradorId,
    required this.colaboradorNombre,
    required this.rolEnProyecto,
    this.fechaAsignacion,
  });

  factory ProjectMember.fromJson(Map<String, dynamic> json, {String? colaboradorNombre}) {
    return ProjectMember(
      id: json['id'] as int,
      proyectoId: json['proyecto_id'] as int,
      colaboradorId: json['colaborador_id'] as int,
      colaboradorNombre: colaboradorNombre ?? json['colaborador_nombre'] as String? ?? '',
      rolEnProyecto: json['rol_en_proyecto'] as String? ?? '',
      fechaAsignacion: json['fecha_asignacion'] != null
          ? DateTime.parse(json['fecha_asignacion'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'proyecto_id': proyectoId,
      'colaborador_id': colaboradorId,
      'colaborador_nombre': colaboradorNombre,
      'rol_en_proyecto': rolEnProyecto,
      'fecha_asignacion': fechaAsignacion?.toIso8601String(),
    };
  }
}
