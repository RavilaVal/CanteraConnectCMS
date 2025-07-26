import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;
import 'dart:async';
import '../../domain/entities/emotion_stats.dart';
import '../../domain/entities/daily_mood_stats.dart';
import '../../domain/entities/mood_percentage.dart';
import '../../domain/entities/user_stats.dart';
import '../../domain/exceptions/unauthorized_exception.dart';

/// Repository class for dashboard-related API calls
class DashboardRepository {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;
  
  /// Creates a new [DashboardRepository] instance
  DashboardRepository({
    Dio? dio,
    FlutterSecureStorage? secureStorage,
  }) : 
    _dio = dio ?? Dio(),
    _secureStorage = secureStorage ?? const FlutterSecureStorage();
  
  /// Fetches today's top mood statistics from the API
  /// 
  /// Makes a GET request to the API and returns an [EmotionStats] entity
  /// Throws [UnauthorizedException] if the API responds with 401 Unauthorized
  Future<EmotionStats?> getTodayTopMood() async {
    // Agregamos un pequeño retraso para asegurar que la UI esté lista
    await Future.delayed(const Duration(milliseconds: 50));
    try {
      developer.log('Fetching today\'s top mood from API', name: 'DashboardRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for top mood API call', name: 'DashboardRepository');
      
      // Configuramos el timeout para la petición
      final options = Options(
        headers: {
          'Authorization': 'Bearer $token',
        },
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      );
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        'https://api-cantera-connect.canteradigital.io/api/Emotion/stats/today-top-mood',
        options: options,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('La solicitud tardó demasiado en completarse');
        },
      );
      
      developer.log('Top mood API response status: ${response.statusCode}', name: 'DashboardRepository');
      developer.log('Top mood API response data: ${response.data}', name: 'DashboardRepository');
      
      // Parse the response data
      final data = response.data;
      
      if (data == null) {
        throw Exception('La respuesta del API no contiene datos');
      }
      
      // Check if the response contains a message indicating no data
      if (data is Map<String, dynamic> && data.containsKey('message') && data['message'] == 'No data for today') {
        developer.log('No mood data available for today', name: 'DashboardRepository');
        return null; // Return null to indicate no data is available
      }
      
      // Create and return the EmotionStats object
      final emotionStats = EmotionStats.fromJson(data);
      
      // Verificamos que los datos sean válidos
      if (emotionStats.mood.isEmpty) {
        throw Exception('Los datos de emoción recibidos no son válidos');
      }
      
      developer.log('Successfully loaded top mood: ${emotionStats.mood}', name: 'DashboardRepository');
      return emotionStats;
    } on DioException catch (dioError) {
      developer.log('DioException in getTodayTopMood: ${dioError.toString()}', name: 'DashboardRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'DashboardRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error fetching today\'s top mood: ${e.toString()}', name: 'DashboardRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
  
  /// Fetches the top moods for the last 30 days from the API
  /// 
  /// Makes a GET request to the API and returns a list of [DailyMoodStats] entities
  Future<List<DailyMoodStats>> getTopMoodsLast30Days() async {
    try {
      developer.log('Fetching top moods for last 30 days from API', name: 'DashboardRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for top moods last 30 days API call', name: 'DashboardRepository');
      
      // Configuramos el timeout para la petición
      final options = Options(
        headers: {
          'Authorization': 'Bearer $token',
        },
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      );
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        'https://api-cantera-connect.canteradigital.io/api/Emotion/stats/top-moods-last-30-days',
        options: options,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('La solicitud tardó demasiado en completarse');
        },
      );
      
      developer.log('Top moods last 30 days API response status: ${response.statusCode}', name: 'DashboardRepository');
      developer.log('Top moods last 30 days API response data: ${response.data}', name: 'DashboardRepository');
      
      // Parse the response data
      final List<dynamic> data = response.data as List<dynamic>;
      
      if (data.isEmpty) {
        throw Exception('La respuesta del API no contiene datos');
      }
      
      // Create and return the list of DailyMoodStats objects
      final List<DailyMoodStats> dailyMoodStats = data.map((item) => DailyMoodStats.fromJson(item)).toList();
      
      // Verificamos que los datos sean válidos
      if (dailyMoodStats.isEmpty) {
        developer.log('Warning: No mood data received for last 30 days', name: 'DashboardRepository');
      }
      
      developer.log('Successfully loaded top moods for last 30 days: ${dailyMoodStats.length} entries', name: 'DashboardRepository');
      return dailyMoodStats;
    } on DioException catch (dioError) {
      developer.log('DioException in getTopMoodsLast30Days: ${dioError.toString()}', name: 'DashboardRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'DashboardRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error fetching top moods for last 30 days: ${e.toString()}', name: 'DashboardRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
  
  /// Fetches today's mood percentage statistics from the API
  /// 
  /// Makes a GET request to the API and returns a list of [MoodPercentage] entities
  /// containing the percentage of each mood for today
  Future<List<MoodPercentage>> getTodayMoodPercentage() async {
    try {
      developer.log('Fetching today\'s mood percentage from API', name: 'DashboardRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for today\'s mood percentage API call', name: 'DashboardRepository');
      
      // Configuramos el timeout para la petición
      final options = Options(
        headers: {
          'Authorization': 'Bearer $token',
        },
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      );
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        'https://api-cantera-connect.canteradigital.io/api/Emotion/stats/today-mood-percentage',
        options: options,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('La solicitud tardó demasiado en completarse');
        },
      );
      
      developer.log('Today\'s mood percentage API response status: ${response.statusCode}', name: 'DashboardRepository');
      developer.log('Today\'s mood percentage API response data: ${response.data}', name: 'DashboardRepository');
      
      // Parse the response data
      final List<dynamic> data = response.data as List<dynamic>;
      
      if (data.isEmpty) {
        developer.log('Warning: No mood percentage data received for today', name: 'DashboardRepository');
        return []; // Return empty list instead of throwing an exception
      }
      
      // Create and return the list of MoodPercentage objects
      final List<MoodPercentage> moodPercentages = data.map((item) => MoodPercentage.fromJson(item as Map<String, dynamic>)).toList();
      
      developer.log('Successfully loaded today\'s mood percentages: ${moodPercentages.length} moods', name: 'DashboardRepository');
      return moodPercentages;
    } on DioException catch (dioError) {
      developer.log('DioException in getTodayMoodPercentage: ${dioError.toString()}', name: 'DashboardRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'DashboardRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error fetching today\'s mood percentages: ${e.toString()}', name: 'DashboardRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
  
  /// Fetches information about workers who have published today and total workers
  /// 
  /// Makes a GET request to the API and returns a [UserStats] entity containing
  /// the number of users who published today and the total number of employees
  Future<UserStats> getTodayUserStats() async {
    try {
      developer.log('Fetching today\'s user stats from API', name: 'DashboardRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for user stats API call', name: 'DashboardRepository');
      
      // Configuramos el timeout para la petición
      final options = Options(
        headers: {
          'Authorization': 'Bearer $token',
        },
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      );
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        'https://api-cantera-connect.canteradigital.io/api/User/cms/stats/today',
        options: options,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('La solicitud tardó demasiado en completarse');
        },
      );
      
      developer.log('User stats API response status: ${response.statusCode}', name: 'DashboardRepository');
      developer.log('User stats API response data: ${response.data}', name: 'DashboardRepository');
      
      // Parse the response data
      final Map<String, dynamic> data = response.data as Map<String, dynamic>;
      
      if (data.isEmpty) {
        throw Exception('La respuesta del API no contiene datos');
      }
      
      // Create and return the UserStats object
      final userStats = UserStats.fromJson(data);
      
      developer.log('Successfully loaded user stats: ${userStats.usersPublishedToday} published today, ${userStats.totalEmployees} total', 
        name: 'DashboardRepository');
      return userStats;
    } on DioException catch (dioError) {
      developer.log('DioException in getTodayUserStats: ${dioError.toString()}', name: 'DashboardRepository', error: dioError);
      
      // Check if the error is a 401 Unauthorized response
      if (dioError.response?.statusCode == 401) {
        developer.log('401 Unauthorized detected - clearing auth token and throwing UnauthorizedException', name: 'DashboardRepository');
        
        // Clear the stored authentication token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Throw custom exception to be handled by the UI layer
        throw const UnauthorizedException('Authentication token expired or invalid');
      }
      
      // For other DioExceptions, rethrow as is
      rethrow;
    } catch (e) {
      developer.log('Error fetching user stats: ${e.toString()}', name: 'DashboardRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
}
