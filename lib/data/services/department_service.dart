import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/department.dart';

class DepartmentService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Department>> getDepartments() async {
    try {
      final collaboratorsMap = await _getCollaboratorsMap();
      
      final response = await _supabase
          .from('departamentos')
          .select()
          .order('nombre', ascending: true);

      return (response as List)
          .map((row) {
            final json = row as Map<String, dynamic>;
            final liderId = json['lider_id'] as int?;
            final liderNombre = liderId != null 
                ? (collaboratorsMap[liderId] ?? 'Sin líder')
                : 'Sin líder';
            
            return Department.fromJson(json, liderNombre: liderNombre);
          })
          .toList();
    } catch (e) {
      throw Exception('Error al obtener departamentos: $e');
    }
  }

  Future<Map<int, String>> _getCollaboratorsMap() async {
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

  Future<void> createDepartment({required Department department}) async {
    try {
      await _supabase.from('departamentos').insert(department.toJson());
    } catch (e) {
      throw Exception('Error al crear departamento: $e');
    }
  }

  Future<void> updateDepartment({required Department department}) async {
    try {
      await _supabase
          .from('departamentos')
          .update(department.toJson())
          .eq('id', department.id);
    } catch (e) {
      throw Exception('Error al actualizar departamento: $e');
    }
  }

  Future<void> deleteDepartment({required int id}) async {
    try {
      await _supabase.from('departamentos').delete().eq('id', id);
    } catch (e) {
      throw Exception('Error al eliminar departamento: $e');
    }
  }
}
