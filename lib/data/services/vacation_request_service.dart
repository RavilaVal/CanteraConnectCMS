import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/vacation_request.dart';

class VacationRequestService {
  final SupabaseClient _supabase = Supabase.instance.client;
  static const String _tableName = 'cantera_connect_solicitud_vacaciones';

  Future<List<VacationRequest>> getVacationRequests() async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select()
          .eq('estado', 'pendiente')
          .order('fecha', ascending: false);

      return (response as List)
          .map((json) => VacationRequest.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener solicitudes de vacaciones: $e');
    }
  }

  Future<List<VacationRequest>> getAllVacationRequests() async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select()
          .order('fecha', ascending: false);

      return (response as List)
          .map((json) => VacationRequest.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener todas las solicitudes de vacaciones: $e');
    }
  }

  Future<List<VacationRequest>> getAcceptedVacationRequests() async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select()
          .eq('estado', 'aceptada')
          .order('fecha', ascending: false);

      return (response as List)
          .map((json) => VacationRequest.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener solicitudes de vacaciones aceptadas: $e');
    }
  }

  Future<void> updateVacationRequestStatus(String id, String status) async {
    try {
      await _supabase
          .from(_tableName)
          .update({'estado': status})
          .eq('id', id);
    } catch (e) {
      throw Exception('Error al actualizar estado de solicitud: $e');
    }
  }

  Future<void> acceptVacationRequest(String id) async {
    await updateVacationRequestStatus(id, 'aceptada');
  }

  Future<void> rejectVacationRequest(String id) async {
    await updateVacationRequestStatus(id, 'rechazada');
  }
}
