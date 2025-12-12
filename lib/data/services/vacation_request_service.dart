import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/vacation_request.dart';
import 'webhook_service.dart';

class VacationRequestService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final WebhookService _webhookService = WebhookService();
  static const String _tableName = 'cantera_connect_solicitud_vacaciones';

  Future<List<VacationRequest>> getVacationRequests() async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select()
          .eq('estado', 'pendiente')
          .order('id', ascending: false);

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

  Future<List<VacationRequest>> getRejectedVacationRequests() async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select()
          .eq('estado', 'rechazada')
          .order('fecha', ascending: false);

      return (response as List)
          .map((json) => VacationRequest.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener solicitudes de vacaciones rechazadas: $e');
    }
  }

  /// Obtiene una solicitud específica por ID
  Future<VacationRequest?> getVacationRequestById(String id) async {
    try {
      final response = await _supabase
          .from(_tableName)
          .select()
          .eq('id', id)
          .single();

      return VacationRequest.fromJson(response);
    } catch (e) {
      throw Exception('Error al obtener solicitud de vacaciones: $e');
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

  Future<void> acceptVacationRequest(String id, {String motivoRechazo = ''}) async {
    try {
      // Enviamos la confirmación al webhook (el API se encargará de actualizar el estado)
      await _webhookService.sendVacationConfirmation(
        id: id,
        estado: 'aceptada',
        motivoRechazo: motivoRechazo,
      );
    } catch (e) {
      throw Exception('Error al aceptar solicitud de vacaciones: $e');
    }
  }

  Future<void> rejectVacationRequest(String id, {String motivoRechazo = ''}) async {
    try {
      // Enviamos la confirmación al webhook (el API se encargará de actualizar el estado)
      await _webhookService.sendVacationConfirmation(
        id: id,
        estado: 'rechazada',
        motivoRechazo: motivoRechazo,
      );
    } catch (e) {
      throw Exception('Error al rechazar solicitud de vacaciones: $e');
    }
  }
}
