import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;
import '../../domain/entities/admin.dart';
import '../../domain/entities/paginated_response.dart';
import '../../domain/exceptions/unauthorized_exception.dart';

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
  /// Makes a GET request to the API and returns a paginated response with Admin entities
  Future<PaginatedResponse<Admin>> getAdmins({int page = 1, int pageSize = 1000, String? query}) async {
    try {
      developer.log('Fetching admins from API', name: 'AdminRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'AdminRepository');
      
      // Make the API call with the token as Bearer token
      String url = 'https://api-cantera-connect.canteradigital.io/api/User/cms/filtered/paginated?page=$page&pageSize=$pageSize&role=administrator';
    
      // Add query parameter if provided
      if (query != null && query.isNotEmpty) {
        url += '&query=$query';
      }
      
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
      
      // Create paginated response with pagination metadata
      final paginatedResponse = PaginatedResponse<Admin>(
        data: admins,
        totalPages: data['totalPages'] as int,
        totalItems: data['totalItems'] as int,
        page: data['page'] as int,
      );
      
      developer.log('Successfully loaded ${admins.length} admins (page ${paginatedResponse.page} of ${paginatedResponse.totalPages})', name: 'AdminRepository');
      return paginatedResponse;
    } on DioException catch (dioError) {
      developer.log('DioException in getAdmins: ${dioError.toString()}', name: 'AdminRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AdminRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error fetching admins: ${e.toString()}', name: 'AdminRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }


  /// Adds a new Admin to the system
  /// 
  /// Makes a POST request to the API with the Admin's information
  Future<Map<String, dynamic>> addAdmin({
    required String firstName,
    required String lastName,
    required String email,
    required bool autogeneratePassword,
    String? password,
  }) async {
    try {
      developer.log('Adding new Admin to API', name: 'AdminRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for add admin API call', name: 'AdminRepository');
      
      // Prepare request body as JSON
      final Map<String, dynamic> requestBody = {
        'fistName': firstName,
        'lastName': lastName,
        'email': email,
        'autogeneratePassword': autogeneratePassword,
        'role': 'administrator',  // Always 'administrator' as specified
        'departmentId': 1,
      };
      
      // Add password only if provided and not autogenerating
      if (!autogeneratePassword && password != null) {
        requestBody['password'] = password;
      }
      
      developer.log('Sending admin data as JSON: ${requestBody.toString()}', name: 'AdminRepository');
      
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
      
      developer.log('Add admin API response status: ${response.statusCode}', name: 'AdminRepository');
      developer.log('Add admin API response data: ${response.data}', name: 'AdminRepository');
      
      return response.data;
    } on DioException catch (dioError) {
      developer.log('DioException in addAdmin: ${dioError.toString()}', name: 'AdminRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AdminRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error adding admin: ${e.toString()}', name: 'AdminRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
  

  /// Updates an existing admin's information
  /// 
  /// Makes a PUT request to the API with the admin's updated information
  Future<Map<String, dynamic>> updateAdmin({
    required int id,
    required String firstName,
    required String lastName,
    required String email,
    required String status
  }) async {
    try {
      developer.log('Updating admin with ID: $id', name: 'AdminRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for update admin API call', name: 'AdminRepository');
      
      // Prepare request body as JSON
      final Map<String, dynamic> requestBody = {
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'status': status,
        'departmentId': 1,
      };
      
      developer.log('Sending updated admin data as JSON: ${requestBody.toString()}', name: 'AdminRepository');
      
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
      
      developer.log('Update admin API response status: ${response.statusCode}', name: 'AdminRepository');
      developer.log('Update admin API response data: ${response.data}', name: 'AdminRepository');
      
      return response.data;
    } on DioException catch (dioError) {
      developer.log('DioException in updateAdmin: ${dioError.toString()}', name: 'AdminRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AdminRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error updating admin: ${e.toString()}', name: 'AdminRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }

  /// Deletes an admin from the system
  /// 
  /// Makes a DELETE request to the API with the admin's ID
  Future<Map<String, dynamic>> deleteAdmin({required int id}) async {
    try {
      developer.log('Deleting admin with ID: $id', name: 'AdminRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for delete admin API call', name: 'AdminRepository');
      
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
      
      developer.log('Delete admin API response status: ${response.statusCode}', name: 'AdminRepository');
      developer.log('Delete admin API response data: ${response.data}', name: 'AdminRepository');
      
      return response.data;
    } on DioException catch (dioError) {
      developer.log('DioException in deleteAdmin: ${dioError.toString()}', name: 'AdminRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AdminRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error deleting admin: ${e.toString()}', name: 'AdminRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }

  /// Updates an admin's password
  /// 
  /// Makes a POST request to the API to update or autogenerate an admin's password
  Future<Map<String, dynamic>> updateAdminPassword({
    required int id,
    required bool autogeneratePassword,
    String? password,
  }) async {
    try {
      developer.log('Updating password for admin with ID: $id', name: 'AdminRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for update password API call', name: 'AdminRepository');
      
      // Prepare request body as JSON
      final Map<String, dynamic> requestBody = {
        'autogeneratePassword': autogeneratePassword,
      };
      
      // Only add password to request body if it's not null and not autogenerating
      if (!autogeneratePassword && password != null) {
        requestBody['password'] = password;
      }
      
      developer.log('Sending password update data as JSON: ${requestBody.toString()}', name: 'AdminRepository');
      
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
      
      developer.log('Update password API response status: ${response.statusCode}', name: 'AdminRepository');
      developer.log('Update password API response data: ${response.data}', name: 'AdminRepository');
      
      return response.data;
    } on DioException catch (dioError) {
      developer.log('DioException in updateAdminPassword: ${dioError.toString()}', name: 'AdminRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AdminRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error updating admin password: ${e.toString()}', name: 'AdminRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }

}