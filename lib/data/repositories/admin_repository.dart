import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;
import '../../domain/entities/admin.dart';

class AdminRepository {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;
  
  AdminRepository({
    Dio? dio,
    FlutterSecureStorage? secureStorage,
  }) : 
    _dio = dio ?? Dio(),
    _secureStorage = secureStorage ?? const FlutterSecureStorage();
  
  /// Fetches workers from the API with pagination
  /// 
  /// Makes a GET request to the API and returns a list of Admin entities
  Future<List<Admin>> getAdmins({int page = 1, int pageSize = 10}) async {
    try {
      developer.log('Fetching admins from API', name: 'AdminRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'AdminRepository');
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        'https://api-cantera-connect.canteradigital.io/api/User/cms/filtered/paginated?page=$page&pageSize=$pageSize&role=administrator',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Admins API response status: ${response.statusCode}', name: 'AdminRepository');
      developer.log('Admins API response data: ${response.data}', name: 'AdminRepository');
      
      // Parse the response data
      final data = response.data;
      final items = data['data'] as List<dynamic>;
      
      final admins = items.map((item) => Admin(
        id: item['id'] as int,
        firstName: item['firstName'] as String,
        lastName: item['lastName'] as String,
        email: item['email'] as String,
        role: item['role'] as String,
        registrationDate: DateTime.parse(item['createdAt'] as String),
        lastAccess: item['lastAccessAt'] != null ? DateTime.parse(item['lastAccessAt'] as String) : null,
        isActive: item['status'] == "inactive" ? false : true,
      )).toList();
      
      developer.log('Successfully loaded ${admins.length} admins', name: 'AdminRepository');
      return admins;
    } catch (e) {
      developer.log('Error fetching admins: ${e.toString()}', name: 'AdminRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
}