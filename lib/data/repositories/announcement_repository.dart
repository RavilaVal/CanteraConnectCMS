import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;
import 'dart:typed_data';
import '../../domain/entities/announcement.dart';
import '../../domain/exceptions/unauthorized_exception.dart';

class AnnouncementRepository {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;
  
  AnnouncementRepository({
    Dio? dio,
    FlutterSecureStorage? secureStorage,
  }) : 
    _dio = dio ?? Dio(),
    _secureStorage = secureStorage ?? const FlutterSecureStorage();
  
  Future<List<Announcement>> getAnnouncements({int page = 1, int pageSize = 100}) async {
    try {
      developer.log('Fetching announcements from API', name: 'AnnouncementRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'AnnouncementRepository');
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        'https://api-cantera-connect.canteradigital.io/api/Announcement/paginated?page=$page&page_size=$pageSize',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Announcements API response status: ${response.statusCode}', name: 'AnnouncementRepository');
      developer.log('Announcements API response data: ${response.data}', name: 'AnnouncementRepository');
      
      // Parse the response data
      final data = response.data;
      final items = data['data'] as List<dynamic>;
      
      final announcements = items.map((item) => Announcement(
        id: item['id'].toString(),
        title: item['title'] as String,
        content: item['content'] as String,
        publishDate: DateTime.parse(item['createdAt'] as String),
        imageUrl: item['imageUrl'] as String?,
      )).toList();
      
      developer.log('Successfully loaded ${announcements.length} announcements', name: 'AnnouncementRepository');
      return announcements;
    } on DioException catch (dioError) {
      developer.log('DioException in getAnnouncements: ${dioError.toString()}', name: 'AnnouncementRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AnnouncementRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error fetching announcements: ${e.toString()}', name: 'AnnouncementRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
  
  Future<Announcement> createAnnouncement({
    required String title, 
    required String content,
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    try {
      developer.log('Creating new announcement', name: 'AnnouncementRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'AnnouncementRepository');
      developer.log('Creating announcement with title: $title', name: 'AnnouncementRepository');
      
      // Prepare the request body as form-data
      final formData = FormData.fromMap({
        'Title': title,
        'Content': content,
      });
      
      // Make the API call with the token as Bearer token and form-data
      final response = await _dio.post(
        'https://api-cantera-connect.canteradigital.io/api/Announcement',
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Create announcement API response status: ${response.statusCode}', name: 'AnnouncementRepository');
      developer.log('Create announcement API response data: ${response.data}', name: 'AnnouncementRepository');
      
      // Parse the response data
      final data = response.data;
      
      // Create and return the new announcement object
      final announcement = Announcement(
        id: data['id'].toString(),
        title: data['title'] as String,
        content: data['content'] as String,
        publishDate: DateTime.parse(data['createdAt'] as String),
        imageUrl: data['imageUrl'] as String?,
      );
      
      developer.log('Successfully created new announcement with ID: ${announcement.id}', name: 'AnnouncementRepository');
      return announcement;
    } on DioException catch (dioError) {
      developer.log('DioException in createAnnouncement: ${dioError.toString()}', name: 'AnnouncementRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AnnouncementRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error creating announcement: ${e.toString()}', name: 'AnnouncementRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
  
  /// Creates a new announcement with image support
  Future<Announcement> createAnnouncementWithImage({
    required String title,
    required String content,
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    try {
      developer.log('Creating new announcement with image support', name: 'AnnouncementRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'AnnouncementRepository');
      developer.log('Creating announcement with title: $title', name: 'AnnouncementRepository');
      
      // Prepare the request body as form-data with dynamic fields
      final Map<String, dynamic> formFields = {
        'Title': title,
        'Content': content,
      };
      
      // Add image if provided
      if (imageBytes != null && imageName != null) {
        formFields['Image'] = MultipartFile.fromBytes(
          imageBytes,
          filename: imageName,
        );
        developer.log('Adding image to form data: $imageName', name: 'AnnouncementRepository');
      }
      
      final formData = FormData.fromMap(formFields);
      
      // Make the API call with the token as Bearer token and form-data
      final response = await _dio.post(
        'https://api-cantera-connect.canteradigital.io/api/Announcement',
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Create announcement API response status: ${response.statusCode}', name: 'AnnouncementRepository');
      developer.log('Create announcement API response data: ${response.data}', name: 'AnnouncementRepository');
      
      // Parse the response data
      final data = response.data;
      
      // Create and return the new announcement object
      final announcement = Announcement(
        id: data['id'].toString(),
        title: data['title'] as String,
        content: data['content'] as String,
        publishDate: DateTime.parse(data['createdAt'] as String),
        imageUrl: data['imageUrl'] as String?,
      );
      
      developer.log('Successfully created new announcement with ID: ${announcement.id}', name: 'AnnouncementRepository');
      return announcement;
    } on DioException catch (dioError) {
      developer.log('DioException in createAnnouncement: ${dioError.toString()}', name: 'AnnouncementRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AnnouncementRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error creating announcement: ${e.toString()}', name: 'AnnouncementRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
  
  /// Updates an existing announcement with the given ID
  /// 
  /// Makes a PUT request to the API with the announcement data
  Future<Announcement> updateAnnouncement({required String id, required String title, required String content}) async {
    try {
      developer.log('Updating announcement with ID: $id', name: 'AnnouncementRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'AnnouncementRepository');
      developer.log('Updating announcement with ID: $id, title: $title', name: 'AnnouncementRepository');
      
      // Prepare the request body as form-data
      final formData = FormData.fromMap({
        'Title': title,
        'Content': content,
      });
      
      // Make the API call with the token as Bearer token and form-data
      final response = await _dio.put(
        'https://api-cantera-connect.canteradigital.io/api/Announcement/$id',
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Update announcement API response status: ${response.statusCode}', name: 'AnnouncementRepository');
      developer.log('Update announcement API response data: ${response.data}', name: 'AnnouncementRepository');
      
      // Parse the response data
      final data = response.data;
      
      // Create and return the updated announcement object
      final announcement = Announcement(
        id: data['id'].toString(),
        title: data['title'] as String,
        content: data['content'] as String,
        publishDate: DateTime.parse(data['updatedAt'] ?? data['createdAt'] as String),
        imageUrl: data['imageUrl'] as String?,
      );
      
      developer.log('Successfully updated announcement with ID: ${announcement.id}', name: 'AnnouncementRepository');
      return announcement;
    } on DioException catch (dioError) {
      developer.log('DioException in updateAnnouncement: ${dioError.toString()}', name: 'AnnouncementRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AnnouncementRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error updating announcement with ID $id: ${e.toString()}', name: 'AnnouncementRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
  
  /// Updates an existing announcement with image support
  Future<Announcement> updateAnnouncementWithImage({
    required String id,
    required String title,
    required String content,
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    try {
      developer.log('Updating announcement with ID: $id with image support', name: 'AnnouncementRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'AnnouncementRepository');
      developer.log('Updating announcement with ID: $id, title: $title', name: 'AnnouncementRepository');
      
      // Prepare the request body as form-data with dynamic fields
      final Map<String, dynamic> formFields = {
        'Title': title,
        'Content': content,
      };
      
      // Add image if provided
      if (imageBytes != null && imageName != null) {
        formFields['Image'] = MultipartFile.fromBytes(
          imageBytes,
          filename: imageName,
        );
        developer.log('Adding image to form data: $imageName', name: 'AnnouncementRepository');
      }
      
      final formData = FormData.fromMap(formFields);
      
      // Make the API call with the token as Bearer token and form-data
      final response = await _dio.put(
        'https://api-cantera-connect.canteradigital.io/api/Announcement/$id',
        data: formData,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Update announcement API response status: ${response.statusCode}', name: 'AnnouncementRepository');
      developer.log('Update announcement API response data: ${response.data}', name: 'AnnouncementRepository');
      
      // Parse the response data
      final data = response.data;
      
      // Create and return the updated announcement object
      final announcement = Announcement(
        id: data['id'].toString(),
        title: data['title'] as String,
        content: data['content'] as String,
        publishDate: DateTime.parse(data['updatedAt'] ?? data['createdAt'] as String),
        imageUrl: data['imageUrl'] as String?,
      );
      
      developer.log('Successfully updated announcement with ID: ${announcement.id}', name: 'AnnouncementRepository');
      return announcement;
    } on DioException catch (dioError) {
      developer.log('DioException in updateAnnouncement: ${dioError.toString()}', name: 'AnnouncementRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AnnouncementRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error updating announcement with ID $id: ${e.toString()}', name: 'AnnouncementRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
  
  /// Deletes an announcement with the given ID
  /// 
  /// Makes a DELETE request to the API
  Future<bool> deleteAnnouncement({required String id}) async {
    try {
      developer.log('Deleting announcement with ID: $id', name: 'AnnouncementRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for API call', name: 'AnnouncementRepository');
      
      // Make the API call with the token as Bearer token
      final response = await _dio.delete(
        'https://api-cantera-connect.canteradigital.io/api/Announcement/$id',
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );
      
      developer.log('Delete announcement API response status: ${response.statusCode}', name: 'AnnouncementRepository');
      
      // Check if the deletion was successful (usually 200 or 204)
      final isSuccess = response.statusCode == 200 || response.statusCode == 204;
      
      if (isSuccess) {
        developer.log('Successfully deleted announcement with ID: $id', name: 'AnnouncementRepository');
      } else {
        developer.log('Failed to delete announcement with ID: $id. Status code: ${response.statusCode}', name: 'AnnouncementRepository');
      }
      
      return isSuccess;
    } on DioException catch (dioError) {
      developer.log('DioException in deleteAnnouncement: ${dioError.toString()}', name: 'AnnouncementRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'AnnouncementRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error deleting announcement with ID $id: ${e.toString()}', name: 'AnnouncementRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
}
