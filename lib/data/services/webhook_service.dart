import 'package:dio/dio.dart';

class WebhookService {
  static const String _baseUrl = 'https://ia.canteradigital.mx';
  static const String _confirmationEndpoint = '/webhook/confirmation';
  
  final Dio _dio;

  WebhookService() : _dio = Dio() {
    _dio.options.baseUrl = _baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 10);
    _dio.options.receiveTimeout = const Duration(seconds: 10);
    _dio.options.headers = {
      'Content-Type': 'application/json',
    };
  }

  /// Envía los datos de confirmación de solicitud de vacaciones al webhook
  Future<void> sendVacationConfirmation({
    required String estado,
    required String nombre,
    required String correo,
    required int cantidadDias,
    required String fechas,
  }) async {
    try {
      final data = {
        'estado': estado,
        'nombre': nombre,
        'correo': correo,
        'cantidadDias': cantidadDias,
        'fechas': fechas,
      };

      final response = await _dio.post(
        _confirmationEndpoint,
        data: data,
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Error en la respuesta del webhook: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout) {
        throw Exception('Timeout al conectar con el webhook de confirmación');
      } else if (e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Timeout al recibir respuesta del webhook');
      } else if (e.response != null) {
        throw Exception('Error del webhook: ${e.response?.statusCode} - ${e.response?.statusMessage}');
      } else {
        throw Exception('Error de conexión con el webhook: ${e.message}');
      }
    } catch (e) {
      throw Exception('Error inesperado al enviar confirmación: $e');
    }
  }
}
