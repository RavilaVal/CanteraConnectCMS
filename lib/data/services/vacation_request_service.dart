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

  Future<void> acceptVacationRequest(String id) async {
    try {
      // Primero obtenemos los datos de la solicitud
      final request = await getVacationRequestById(id);
      if (request == null) {
        throw Exception('Solicitud no encontrada');
      }

      // Actualizamos el estado en la base de datos
      await updateVacationRequestStatus(id, 'aceptada');

      // Enviamos la confirmación al webhook
      await _webhookService.sendVacationConfirmation(
        estado: 'aceptada',
        nombre: request.nombre,
        correo: request.correo,
        cantidadDias: request.cantidadDias,
        fechas: request.fechas,
      );
    } catch (e) {
      throw Exception('Error al aceptar solicitud de vacaciones: $e');
    }
  }

  Future<void> rejectVacationRequest(String id) async {
    try {
      // Primero obtenemos los datos de la solicitud
      final request = await getVacationRequestById(id);
      if (request == null) {
        throw Exception('Solicitud no encontrada');
      }

      // Actualizamos el estado en la base de datos
      await updateVacationRequestStatus(id, 'rechazada');

      // Enviamos la confirmación al webhook
      await _webhookService.sendVacationConfirmation(
        estado: 'rechazada',
        nombre: request.nombre,
        correo: request.correo,
        cantidadDias: request.cantidadDias,
        fechas: request.fechas,
      );
    } catch (e) {
      throw Exception('Error al rechazar solicitud de vacaciones: $e');
    }
  }
}
