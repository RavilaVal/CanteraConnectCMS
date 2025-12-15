import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/project_member.dart';

class ProjectService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Project>> getProjects() async {
    try {
      final response = await _supabase
          .from('proyectos')
          .select()
          .order('nombre', ascending: true);

      final projects = <Project>[];
      
      for (final row in (response as List)) {
        final json = row as Map<String, dynamic>;
        final projectId = json['id'] as int;
        final pmId = json['pm_id'] as int?;
        
        String pmNombre = '';
        if (pmId != null) {
          final collaboratorResponse = await _supabase
              .from('colaboradores')
              .select('nombre')
              .eq('id', pmId)
              .maybeSingle();
          
          if (collaboratorResponse != null) {
            pmNombre = collaboratorResponse['nombre'] as String? ?? '';
          }
        }
        
        final membersResponse = await _supabase
            .from('proyecto_integrantes')
            .select()
            .eq('proyecto_id', projectId);
        
        final members = <ProjectMember>[];
        for (final memberRow in (membersResponse as List)) {
          final memberJson = memberRow as Map<String, dynamic>;
          final colaboradorId = memberJson['colaborador_id'] as int?;
          
          String colaboradorNombre = '';
          if (colaboradorId != null) {
            final colaboradorResponse = await _supabase
                .from('colaboradores')
                .select('nombre')
                .eq('id', colaboradorId)
                .maybeSingle();
            
            if (colaboradorResponse != null) {
              colaboradorNombre = colaboradorResponse['nombre'] as String? ?? '';
            }
          }
          
          members.add(ProjectMember.fromJson(
            memberJson,
            colaboradorNombre: colaboradorNombre,
          ));
        }
        
        projects.add(Project.fromJson({
          ...json,
          'pm_nombre': pmNombre,
          'integrantes': members.map((m) => m.toJson()).toList(),
        }));
      }
      
      return projects;
    } catch (e) {
      throw Exception('Error al obtener proyectos: $e');
    }
  }

  Future<void> createProject({required Project project}) async {
    try {
      await _supabase.from('proyectos').insert(project.toJson(includeId: false));
    } catch (e) {
      throw Exception('Error al crear proyecto: $e');
    }
  }

  Future<void> updateProject({required Project project}) async {
    try {
      await _supabase
          .from('proyectos')
          .update(project.toJson())
          .eq('id', project.id);
    } catch (e) {
      throw Exception('Error al actualizar proyecto: $e');
    }
  }

  Future<void> deleteProject({required int id}) async {
    try {
      await _supabase.from('proyectos').delete().eq('id', id);
    } catch (e) {
      throw Exception('Error al eliminar proyecto: $e');
    }
  }

  Future<void> addProjectMember({required ProjectMember member}) async {
    try {
      await _supabase.from('proyecto_integrantes').insert({
        'proyecto_id': member.proyectoId,
        'colaborador_id': member.colaboradorId,
        'rol_en_proyecto': member.rolEnProyecto,
        'fecha_asignacion': member.fechaAsignacion?.toIso8601String() ?? DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Error al agregar integrante: $e');
    }
  }

  Future<void> updateProjectMember({required ProjectMember member}) async {
    try {
      await _supabase
          .from('proyecto_integrantes')
          .update({
            'rol_en_proyecto': member.rolEnProyecto,
            'fecha_asignacion': member.fechaAsignacion?.toIso8601String(),
          })
          .eq('id', member.id);
    } catch (e) {
      throw Exception('Error al actualizar integrante: $e');
    }
  }

  Future<void> deleteProjectMember({required int id}) async {
    try {
      await _supabase.from('proyecto_integrantes').delete().eq('id', id);
    } catch (e) {
      throw Exception('Error al eliminar integrante: $e');
    }
  }
}
