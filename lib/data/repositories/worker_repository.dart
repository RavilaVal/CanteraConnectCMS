import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;
import '../../domain/entities/worker.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/paginated_response.dart';
import '../../domain/exceptions/unauthorized_exception.dart';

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
  /// Makes a GET request to the API and returns a paginated response with Worker entities
  /// Throws [UnauthorizedException] if the API responds with 401 Unauthorized
  Future<PaginatedResponse<Worker>> getWorkers({int page = 1, int pageSize = 1000, String? query, int? departmentId}) async {
    try {
      developer.log('Fetching workers from API', name: 'WorkerRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'WorkerRepository');
      
      // Build the URL with query parameter if provided
      String url = 'https://api-cantera-connect.canteradigital.io/api/User/cms/filtered/paginated?page=$page&pageSize=$pageSize&role=employee';
      if (query != null && query.isNotEmpty) {
        url += '&query=$query';
      }
      if (departmentId != null) {
        url += '&departmentId=$departmentId';
      }
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        url,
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
        departmentId: item['departmentId'] as int?,
        departmentName: item['departmentName'] as String?,
        registrationDate: DateTime.parse(item['createdAt'] as String),
        lastAccess: item['lastAccessAt'] != null ? DateTime.parse(item['lastAccessAt'] as String) : null,
        isActive: item['status'] == "inactive" ? false : true,
      )).toList();
      
      // Create paginated response with pagination metadata
      final paginatedResponse = PaginatedResponse<Worker>(
        data: workers,
        totalPages: data['totalPages'] as int,
        totalItems: data['totalItems'] as int,
        page: data['page'] as int,
      );
      
      developer.log('Successfully loaded ${workers.length} workers (page ${paginatedResponse.page} of ${paginatedResponse.totalPages})', name: 'WorkerRepository');
      return paginatedResponse;
    } on DioException catch (dioError) {
      developer.log('DioException in getWorkers: ${dioError.toString()}', name: 'WorkerRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'WorkerRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error fetching workers: ${e.toString()}', name: 'WorkerRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }

  /// Fetches all departments from the API
  /// 
  /// Makes a GET request to the API and returns a list of Department entities
  /// Throws [UnauthorizedException] if the API responds with 401 Unauthorized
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
        nombre: item['name'] as String,
        liderId: null,
        liderNombre: '',
      )).toList();
      
      developer.log('Successfully loaded ${departments.length} departments', name: 'WorkerRepository');
      return departments;
    } on DioException catch (dioError) {
      developer.log('DioException in getDepartments: ${dioError.toString()}', name: 'WorkerRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'WorkerRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error fetching departments: ${e.toString()}', name: 'WorkerRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }

  /// Adds a new worker to the system
  /// 
  /// Makes a POST request to the API with the worker's information
  /// Throws [UnauthorizedException] if the API responds with 401 Unauthorized
  Future<Map<String, dynamic>> addWorker({
    required String firstName,
    required String lastName,
    required String email,
    required bool autogeneratePassword,
    String? password,
    required int departmentId,
  }) async {
    try {
      developer.log('Adding new worker to API', name: 'WorkerRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for add worker API call', name: 'WorkerRepository');
      
      // Prepare request body as JSON
      final Map<String, dynamic> requestBody = {
        'fistName': firstName,
        'lastName': lastName,
        'email': email,
        'autogeneratePassword': autogeneratePassword,
        'role': 'employee',  // Always 'employee' as specified
        'departmentId': departmentId,
      };
      
      // Add password only if provided and not autogenerating
      if (!autogeneratePassword && password != null) {
        requestBody['password'] = password;
      }
      
      developer.log('Sending worker data as JSON: ${requestBody.toString()}', name: 'WorkerRepository');
      
      // Make the API call with the token as Bearer token and JSON data
      final response = await _dio.post(
        'https://api-cantera-connect.canteradigital.io/api/User/cms',
        data: requestBody,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Add worker API response status: ${response.statusCode}', name: 'WorkerRepository');
      developer.log('Add worker API response data: ${response.data}', name: 'WorkerRepository');
      
      return response.data;
    } on DioException catch (dioError) {
      developer.log('DioException in addWorker: ${dioError.toString()}', name: 'WorkerRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'WorkerRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error adding worker: ${e.toString()}', name: 'WorkerRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }

  /// Updates an existing worker's information
  /// 
  /// Makes a PUT request to the API with the worker's updated information
  /// Throws [UnauthorizedException] if the API responds with 401 Unauthorized
  Future<Map<String, dynamic>> updateWorker({
    required int id,
    required String firstName,
    required String lastName,
    required String email,
    required String status,
    int? departmentId,
  }) async {
    try {
      developer.log('Updating worker with ID: $id', name: 'WorkerRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for update worker API call', name: 'WorkerRepository');
      
      // Prepare request body as JSON
      final Map<String, dynamic> requestBody = {
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'status': status,
        if (departmentId != null) 'departmentId': departmentId,
      };
      
      developer.log('Sending updated worker data as JSON: ${requestBody.toString()}', name: 'WorkerRepository');
      
      // Make the PUT API call with the token as Bearer token and JSON data
      final response = await _dio.put(
        'https://api-cantera-connect.canteradigital.io/api/User/cms/$id',
        data: requestBody,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Update worker API response status: ${response.statusCode}', name: 'WorkerRepository');
      developer.log('Update worker API response data: ${response.data}', name: 'WorkerRepository');
      
      return response.data;
    } on DioException catch (dioError) {
      developer.log('DioException in updateWorker: ${dioError.toString()}', name: 'WorkerRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'WorkerRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error updating worker: ${e.toString()}', name: 'WorkerRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }

  /// Deletes a worker from the system
  /// 
  /// Makes a DELETE request to the API with the worker's ID
  /// Throws [UnauthorizedException] if the API responds with 401 Unauthorized
  Future<Map<String, dynamic>> deleteWorker({required int id}) async {
    try {
      developer.log('Deleting worker with ID: $id', name: 'WorkerRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for delete worker API call', name: 'WorkerRepository');
      
      // Make the DELETE API call with the token as Bearer token
      final response = await _dio.delete(
        'https://api-cantera-connect.canteradigital.io/api/User/cms/$id',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Delete worker API response status: ${response.statusCode}', name: 'WorkerRepository');
      developer.log('Delete worker API response data: ${response.data}', name: 'WorkerRepository');
      
      return response.data;
    } on DioException catch (dioError) {
      developer.log('DioException in deleteWorker: ${dioError.toString()}', name: 'WorkerRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'WorkerRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error deleting worker: ${e.toString()}', name: 'WorkerRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }

  /// Updates a worker's password
  /// 
  /// Makes a POST request to the API to update or autogenerate a worker's password
  /// Throws [UnauthorizedException] if the API responds with 401 Unauthorized
  Future<Map<String, dynamic>> updateWorkerPassword({
    required int id,
    required bool autogeneratePassword,
    String? password,
  }) async {
    try {
      developer.log('Updating password for worker with ID: $id', name: 'WorkerRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for update password API call', name: 'WorkerRepository');
      
      // Prepare request body as JSON
      final Map<String, dynamic> requestBody = {
        'autogeneratePassword': autogeneratePassword,
      };
      
      // Only add password to request body if it's not null and not autogenerating
      if (!autogeneratePassword && password != null) {
        requestBody['password'] = password;
      }
      
      developer.log('Sending password update data as JSON: ${requestBody.toString()}', name: 'WorkerRepository');
      
      // Make the POST API call with the token as Bearer token and JSON data
      final response = await _dio.post(
        'https://api-cantera-connect.canteradigital.io/api/User/cms/$id/update-password',
        data: requestBody,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Update password API response status: ${response.statusCode}', name: 'WorkerRepository');
      developer.log('Update password API response data: ${response.data}', name: 'WorkerRepository');
      
      return response.data;
    } on DioException catch (dioError) {
      developer.log('DioException in updateWorkerPassword: ${dioError.toString()}', name: 'WorkerRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'WorkerRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error updating worker password: ${e.toString()}', name: 'WorkerRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
}
