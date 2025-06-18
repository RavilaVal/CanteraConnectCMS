import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;
import '../../domain/entities/announcement.dart';

class AnnouncementRepository {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;
  
  AnnouncementRepository({
    Dio? dio,
    FlutterSecureStorage? secureStorage,
  }) : 
    _dio = dio ?? Dio(),
    _secureStorage = secureStorage ?? const FlutterSecureStorage();
  
  Future<List<Announcement>> getAnnouncements({int page = 1, int pageSize = 2}) async {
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
    } catch (e) {
      developer.log('Error fetching announcements: ${e.toString()}', name: 'AnnouncementRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
}
