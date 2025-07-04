import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;
import '../../domain/entities/worker.dart';
import '../../domain/entities/department.dart';

class WorkerRepository {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;
  
  WorkerRepository({
    Dio? dio,
    FlutterSecureStorage? secureStorage,
  }) : 
    _dio = dio ?? Dio(),
    _secureStorage = secureStorage ?? const FlutterSecureStorage();
  
  /// Fetches workers from the API with pagination
  /// 
  /// Makes a GET request to the API and returns a list of Worker entities
  Future<List<Worker>> getWorkers({int page = 1, int pageSize = 10}) async {
    try {
      developer.log('Fetching workers from API', name: 'WorkerRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'WorkerRepository');
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        'https://api-cantera-connect.canteradigital.io/api/User/cms/filtered/paginated?page=$page&pageSize=$pageSize&role=employee',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Workers API response status: ${response.statusCode}', name: 'WorkerRepository');
      developer.log('Workers API response data: ${response.data}', name: 'WorkerRepository');
      
      // Parse the response data
      final data = response.data;
      final items = data['data'] as List<dynamic>;
      
      final workers = items.map((item) => Worker(
        id: item['id'] as int,
        firstName: item['firstName'] as String,
        lastName: item['lastName'] as String,
        email: item['email'] as String,
        departmentId: item['departmentId'] as int,
        departmentName: item['departmentName'] as String,
        registrationDate: DateTime.parse(item['createdAt'] as String),
        lastAccess: item['lastAccessAt'] != null ? DateTime.parse(item['lastAccessAt'] as String) : null,
        isActive: item['status'] == "inactive" ? false : true,
      )).toList();
      
      developer.log('Successfully loaded ${workers.length} workers', name: 'WorkerRepository');
      return workers;
    } catch (e) {
      developer.log('Error fetching workers: ${e.toString()}', name: 'WorkerRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }

  /// Fetches all departments from the API
  /// 
  /// Makes a GET request to the API and returns a list of Department entities
  Future<List<Department>> getDepartments() async {
    try {
      developer.log('Fetching departments from API', name: 'WorkerRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for departments API call', name: 'WorkerRepository');
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        'https://api-cantera-connect.canteradigital.io/api/Department/all',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Departments API response status: ${response.statusCode}', name: 'WorkerRepository');
      developer.log('Departments API response data: ${response.data}', name: 'WorkerRepository');
      
      // Parse the response data
      final data = response.data as List<dynamic>;
      
      final departments = data.map((item) => Department(
        id: item['id'] as int,
        name: item['name'] as String,
      )).toList();
      
      developer.log('Successfully loaded ${departments.length} departments', name: 'WorkerRepository');
      return departments;
    } catch (e) {
      developer.log('Error fetching departments: ${e.toString()}', name: 'WorkerRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
}
