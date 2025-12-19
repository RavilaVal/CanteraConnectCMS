import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/collaborator.dart';

class CollaboratorService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<Map<int, String>> getDepartmentsMap() async {
    final response = await _supabase.from('departamentos').select();

    final map = <int, String>{};
    for (final row in (response as List)) {
      final json = row as Map<String, dynamic>;
      final id = json['id'];
      if (id is! int) continue;
      final nombre = (json['nombre'] ?? json['name'] ?? '').toString();
      map[id] = nombre;
    }
    return map;
  }

  Future<List<MapEntry<int, String>>> getDepartmentsList() async {
    final map = await getDepartmentsMap();
    final list = map.entries.toList();
    list.sort((a, b) => a.value.compareTo(b.value));
    return list;
  }

  Future<Map<int, String>> getCollaboratorsMap() async {
    final response = await _supabase.from('colaboradores').select('id, nombre');

    final map = <int, String>{};
    for (final row in (response as List)) {
      final json = row as Map<String, dynamic>;
      final id = json['id'];
      if (id is! int) continue;
      final nombre = (json['nombre'] ?? '').toString();
      map[id] = nombre;
    }
    return map;
  }

  Future<List<MapEntry<int, String>>> getCollaboratorsList() async {
    final map = await getCollaboratorsMap();
    final list = map.entries.toList();
    list.sort((a, b) => a.value.compareTo(b.value));
    return list;
  }

  Future<List<Collaborator>> getCollaborators({String? query, int? departmentId}) async {
    try {
      final departments = await getDepartmentsMap();

      var request = _supabase.from('colaboradores').select();

      final normalizedQuery = query?.trim();
      if (normalizedQuery != null && normalizedQuery.isNotEmpty) {
        final q = normalizedQuery.replaceAll(',', ' ');
        request = request.or('nombre.ilike.%$q%,correo.ilike.%$q%');
      }

      if (departmentId != null) {
        request = request.eq('departamento_id', departmentId);
      }

      final response = await request.order('nombre', ascending: true);

      return (response as List)
          .map((row) {
            final json = row as Map<String, dynamic>;
            final rawDeptId = json['departamento_id'] ?? json['departamentoId'];
            final deptId = rawDeptId is int
                ? rawDeptId
                : (rawDeptId is String ? int.tryParse(rawDeptId) : null);
            final deptName = deptId != null ? (departments[deptId] ?? '') : '';
            return Collaborator.fromJson(json, departamentoNombre: deptName);
          })
          .toList();
    } catch (e) {
      throw Exception('Error al obtener colaboradores: $e');
    }
  }

  Future<void> createCollaborator({required Collaborator collaborator}) async {
    try {
      await _supabase.from('colaboradores').insert(collaborator.toJson());
    } catch (e) {
      throw Exception('Error al crear colaborador: $e');
    }
  }

  Future<void> updateCollaborator({required Collaborator collaborator}) async {
    try {
      await _supabase
          .from('colaboradores')
          .update(collaborator.toJson())
          .eq('id', collaborator.id);
    } catch (e) {
      throw Exception('Error al actualizar colaborador: $e');
    }
  }

  Future<void> deleteCollaborator({required int id}) async {
    try {
      await _supabase.from('colaboradores').delete().eq('id', id);
    } catch (e) {
      throw Exception('Error al eliminar colaborador: $e');
    }
  }

  Future<int?> getRemainingVacationDays(String email) async {
    try {
      final response = await _supabase
          .from('colaboradores')
          .select('dias_vacaciones_restantes')
          .eq('correo', email)
          .maybeSingle();

      if (response == null) {
        return null;
      }

      return response['dias_vacaciones_restantes'] as int?;
    } catch (e) {
      throw Exception('Error al obtener días de vacaciones restantes: $e');
    }
  }
}
