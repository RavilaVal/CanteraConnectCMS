import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
  Future<Map<String, dynamic>> getDailyMoodStats({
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
      rethrow; // Rethrow to let the caller handle the error
    }
  }
}
