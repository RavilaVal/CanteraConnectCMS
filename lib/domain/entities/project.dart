import 'project_member.dart';

class Project {
  final int id;
  final String nombre;
  final String cliente;
  final int pmId;
  final String pmNombre;
  final List<ProjectMember> integrantes;

  const Project({
    required this.id,
    required this.nombre,
    required this.cliente,
    required this.pmId,
    required this.pmNombre,
    this.integrantes = const [],
  });

  factory Project.fromJson(Map<String, dynamic> json) {
    final integrantesList = json['integrantes'] as List<dynamic>? ?? [];
    return Project(
      id: json['id'] as int,
      nombre: json['nombre'] as String? ?? '',
      cliente: json['cliente'] as String? ?? '',
      pmId: json['pm_id'] as int? ?? 0,
      pmNombre: json['pm_nombre'] as String? ?? '',
      integrantes: integrantesList
          .map((e) => ProjectMember.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    final json = {
      'nombre': nombre,
      'cliente': cliente,
      'pm_id': pmId,
    };
    
    if (includeId) {
      json['id'] = id;
    }
    
    return json;
  }

  Project copyWith({
    int? id,
    String? nombre,
    String? cliente,
    int? pmId,
    String? pmNombre,
    List<ProjectMember>? integrantes,
  }) {
    return Project(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      cliente: cliente ?? this.cliente,
      pmId: pmId ?? this.pmId,
      pmNombre: pmNombre ?? this.pmNombre,
      integrantes: integrantes ?? this.integrantes,
    );
  }
}
