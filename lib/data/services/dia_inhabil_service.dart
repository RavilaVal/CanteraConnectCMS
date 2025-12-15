import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/dia_inhabil.dart';

class DiaInhabilService {
  final SupabaseClient _supabase = Supabase.instance.client;
  static const String _tableName = 'dias_inhabiles';

  Future<List<DiaInhabil>> getDiasInhabiles() async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select()
          .order('fecha', ascending: false);

      return (response as List)
          .map((json) => DiaInhabil.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener días inhábiles: $e');
    }
  }

  Future<void> createDiaInhabil({required DiaInhabil diaInhabil}) async {
    try {
      final data = {
        'nombre': diaInhabil.nombre,
        'fecha': diaInhabil.fecha.toIso8601String().split('T')[0],
      };

      await _supabase.from(_tableName).insert(data);
    } catch (e) {
      throw Exception('Error al crear día inhábil: $e');
    }
  }

  Future<void> updateDiaInhabil({required DiaInhabil diaInhabil}) async {
    try {
      final data = {
        'nombre': diaInhabil.nombre,
        'fecha': diaInhabil.fecha.toIso8601String().split('T')[0],
      };

      await _supabase.from(_tableName).update(data).eq('id', diaInhabil.id);
    } catch (e) {
      throw Exception('Error al actualizar día inhábil: $e');
    }
  }

  Future<void> deleteDiaInhabil({required int id}) async {
    try {
      await _supabase.from(_tableName).delete().eq('id', id);
    } catch (e) {
      throw Exception('Error al eliminar día inhábil: $e');
    }
  }
}
