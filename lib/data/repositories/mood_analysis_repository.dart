import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:developer' as developer;
import 'dart:async';
import '../../domain/entities/daily_mood_stats.dart';
import '../../domain/entities/mood_percentage.dart';

/// Repository class for mood analysis-related API calls
class MoodAnalysisRepository {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;
  
  /// Creates a new [MoodAnalysisRepository] instance
  MoodAnalysisRepository({
    Dio? dio,
    FlutterSecureStorage? secureStorage,
  }) : 
    _dio = dio ?? Dio(),
    _secureStorage = secureStorage ?? const FlutterSecureStorage();
  
  /// Fetches daily mood statistics for a date range from the API
  /// 
  /// Makes a GET request to the API and returns a map containing:
  /// - dailyTopMoods: List of [DailyMoodStats] entities
  /// - moodPercentages: List of [MoodPercentage] entities
  /// 
  /// [startDate] and [endDate] must be in 'YYYY-MM-DD' format
  /// [moodId] is optional and filters results by mood (0 means 'Todos'/All moods)
  /// [context] is required for navigation in case of 401 Unauthorized errors
  Future<Map<String, dynamic>> getDailyMoodStats({
    required BuildContext context,
    required String startDate,
    required String endDate,
    int moodId = 0,
  }) async {
    try {
      developer.log('Fetching daily mood stats from API for date range: $startDate to $endDate${moodId > 0 ? ', mood filter: $moodId' : ''}', 
        name: 'MoodAnalysisRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for daily mood stats API call', 
        name: 'MoodAnalysisRepository');
      
      // Configure request options with timeout and authentication
      final options = Options(
        headers: {
          'Authorization': 'Bearer $token',
        },
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      );
      
      // Build the API URL with or without the mood_id parameter based on the moodId value
      String url = 'https://api-cantera-connect.canteradigital.io/api/Emotion/stats/daily-mood-stats/filtered?start_date=$startDate&end_date=$endDate';
      
      // Only add the mood_id parameter if moodId is not 0 (not 'Todos')
      if (moodId > 0) {
        url += '&mood_id=$moodId';
      }
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        url,
        options: options,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('La solicitud tardó demasiado en completarse');
        },
      );
      
      developer.log('Daily mood stats API response status: ${response.statusCode}', 
        name: 'MoodAnalysisRepository');
      developer.log('Daily mood stats API response data: ${response.data}', 
        name: 'MoodAnalysisRepository');
      
      // Parse the response data
      final Map<String, dynamic> data = response.data as Map<String, dynamic>;
      
      if (data.isEmpty) {
        throw Exception('La respuesta del API no contiene datos');
      }
      
      // Process dailyTopMoods data
      final List<dynamic> dailyTopMoodsJson = data['dailyTopMoods'] as List<dynamic>;
      final List<Map<String, dynamic>> dailyTopMoodsData = dailyTopMoodsJson
          .map((item) => {
                'date': item['date'] as String,
                'mood': item['mood'] as String,
                // The count field is not used in DailyMoodStats, but we keep it for reference
              })
          .toList();
      
      final List<DailyMoodStats> dailyTopMoods = dailyTopMoodsData
          .map((item) => DailyMoodStats.fromJson(item))
          .toList();
      
      // Process moodPercentages data
      final List<dynamic> moodPercentagesJson = data['moodPercentages'] as List<dynamic>;
      final List<MoodPercentage> moodPercentages = moodPercentagesJson
          .map((item) => MoodPercentage.fromJson(item as Map<String, dynamic>))
          .toList();
      
      developer.log('Successfully loaded daily mood stats: ${dailyTopMoods.length} daily moods, ${moodPercentages.length} mood percentages', 
        name: 'MoodAnalysisRepository');
      
      // Return the processed data
      return {
        'dailyTopMoods': dailyTopMoods,
        'moodPercentages': moodPercentages,
      };
    } catch (e) {
      developer.log('Error fetching daily mood stats: ${e.toString()}', 
        name: 'MoodAnalysisRepository', error: e);
      
      // Handle 401 Unauthorized errors by redirecting to login
      if (e is DioException && e.response?.statusCode == 401) {
        developer.log('401 Unauthorized error detected, redirecting to login', 
          name: 'MoodAnalysisRepository');
        
        // Clear the stored auth token since it's invalid
        await _secureStorage.delete(key: 'auth_token');
        
        // Navigate to login screen
        if (context.mounted) {
          context.go('/login');
        }
        
        throw Exception('Sesión expirada. Por favor, inicia sesión nuevamente.');
      }
      
      rethrow; // Rethrow to let the caller handle the error
    }
  }

  /// Fetches daily mood full statistics paginated from the API
  /// 
  /// Makes a GET request to the paginated API and returns a list of daily mood statistics.
  /// Each item contains:
  /// - date: String - The date of the statistics
  /// - totalEmotions: int - Total number of emotions recorded
  /// - topMood: String - The most frequent mood for that date
  /// - moods: List of mood objects with mood name, count, and percentage
  /// 
  /// Uses page=1 and page_size=100 by default
  Future<List<Map<String, dynamic>>> getDailyMoodFullStatsPaginated() async {
    try {
      developer.log('Fetching daily mood full stats paginated from API', 
        name: 'MoodAnalysisRepository');
      
      // Get the authentication token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('No authentication token found');
      }
      
      developer.log('Retrieved auth token for daily mood full stats paginated API call', 
        name: 'MoodAnalysisRepository');
      
      // Configure request options with timeout and authentication
      final options = Options(
        headers: {
          'Authorization': 'Bearer $token',
        },
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      );
      
      // API URL with pagination parameters
      const String url = 'https://api-cantera-connect.canteradigital.io/api/Emotion/stats/daily-mood-full-stats-paginated?page=1&page_size=100';
      
      developer.log('Making GET request to: $url', 
        name: 'MoodAnalysisRepository');
      
      // Make the API call with the token as Bearer token
      final response = await _dio.get(
        url,
        options: options,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('La solicitud tardó demasiado en completarse');
        },
      );
      
      developer.log('Daily mood full stats paginated API response status: ${response.statusCode}', 
        name: 'MoodAnalysisRepository');
      developer.log('Daily mood full stats paginated API response data: ${response.data}', 
        name: 'MoodAnalysisRepository');
      
      // Parse the response data
      final Map<String, dynamic> responseData = response.data as Map<String, dynamic>;
      
      if (responseData.isEmpty || !responseData.containsKey('data')) {
        throw Exception('La respuesta del API no contiene el campo data');
      }
      
      // Extract the data list from the response
      final List<dynamic> dataList = responseData['data'] as List<dynamic>;
      
      // Convert to List<Map<String, dynamic>> and validate structure
      final List<Map<String, dynamic>> dailyMoodStats = dataList.map((item) {
        final Map<String, dynamic> itemMap = item as Map<String, dynamic>;
        
        // Validate required fields
        if (!itemMap.containsKey('date') || 
            !itemMap.containsKey('totalEmotions') || 
            !itemMap.containsKey('topMood') || 
            !itemMap.containsKey('moods')) {
          throw Exception('Estructura de datos inválida en la respuesta del API');
        }
        
        // Validate moods structure
        final List<dynamic> moods = itemMap['moods'] as List<dynamic>;
        for (final mood in moods) {
          final Map<String, dynamic> moodMap = mood as Map<String, dynamic>;
          if (!moodMap.containsKey('mood') || 
              !moodMap.containsKey('count') || 
              !moodMap.containsKey('percentage')) {
            throw Exception('Estructura de datos inválida en el campo moods');
          }
        }
        
        return itemMap;
      }).toList();
      
      developer.log('Successfully loaded daily mood full stats paginated: ${dailyMoodStats.length} items', 
        name: 'MoodAnalysisRepository');
      
      return dailyMoodStats;
    } catch (e) {
      developer.log('Error fetching daily mood full stats paginated: ${e.toString()}', 
        name: 'MoodAnalysisRepository', error: e);
      rethrow; // Rethrow to let the caller handle the error
    }
  }
}
