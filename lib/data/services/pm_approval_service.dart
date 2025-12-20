import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/pm_approval.dart';

class PmApprovalService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<PmApproval>> getPmApprovalsByRequestId(String requestId) async {
    try {
      print('🔍 Buscando aprobaciones de PM para solicitud: $requestId');
      
      final response = await _supabase
          .from('solicitud_pm')
          .select('solicitud_id, pm_id, aprobada, motivo_rechazo, colaboradores:pm_id(nombre)')
          .eq('solicitud_id', requestId);

      print('📦 Respuesta de Supabase: $response');
      print('📊 Cantidad de aprobaciones encontradas: ${(response as List).length}');

      return (response as List).map((json) {
        print('🔧 Procesando JSON: $json');
        final pmNombre = json['colaboradores']?['nombre']?.toString() ?? 'Desconocido';
        
        return PmApproval.fromJson({
          'solicitud_id': json['solicitud_id'],
          'pm_id': json['pm_id'],
          'aprobada': json['aprobada'],
          'motivo_rechazo': json['motivo_rechazo'],
          'pm_nombre': pmNombre,
        });
      }).toList();
    } catch (e) {
      print('❌ Error al obtener aprobaciones de PM: $e');
      throw Exception('Error al obtener aprobaciones de PM: $e');
    }
  }
}
