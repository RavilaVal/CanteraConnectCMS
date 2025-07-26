import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/mood_analysis_repository.dart';
import '../../domain/entities/daily_mood_stats.dart';
import '../../domain/entities/mood_percentage.dart';
import '../../domain/exceptions/unauthorized_exception.dart';
import '../../data/services/navigation_service.dart';
import 'dart:developer' as developer;

/// Provider for the MoodAnalysisRepository
final moodAnalysisRepositoryProvider = Provider<MoodAnalysisRepository>((ref) {
  return MoodAnalysisRepository();
});

/// State class for mood analysis data
class MoodAnalysisState {
  final bool isLoading;
  final String? errorMessage;
  final List<DailyMoodStats>? dailyTopMoods;
  final List<MoodPercentage>? moodPercentages;
  final List<Map<String, dynamic>>? dailyMoodFullStats;
  final bool isLoadingFullStats;
  final String? fullStatsErrorMessage;

  const MoodAnalysisState({
    this.isLoading = false,
    this.errorMessage,
    this.dailyTopMoods,
    this.moodPercentages,
    this.dailyMoodFullStats,
    this.isLoadingFullStats = false,
    this.fullStatsErrorMessage,
  });

  /// Creates a copy of this state with the given fields replaced
  MoodAnalysisState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<DailyMoodStats>? dailyTopMoods,
    List<MoodPercentage>? moodPercentages,
    List<Map<String, dynamic>>? dailyMoodFullStats,
    bool? isLoadingFullStats,
    String? fullStatsErrorMessage,
  }) {
    return MoodAnalysisState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      dailyTopMoods: dailyTopMoods ?? this.dailyTopMoods,
      moodPercentages: moodPercentages ?? this.moodPercentages,
      dailyMoodFullStats: dailyMoodFullStats ?? this.dailyMoodFullStats,
      isLoadingFullStats: isLoadingFullStats ?? this.isLoadingFullStats,
      fullStatsErrorMessage: fullStatsErrorMessage ?? this.fullStatsErrorMessage,
    );
  }

  /// Initial state with loading set to false and no data
  factory MoodAnalysisState.initial() => const MoodAnalysisState();
}

/// Notifier for mood analysis data
class MoodAnalysisNotifier extends StateNotifier<MoodAnalysisState> {
  final MoodAnalysisRepository _repository;

  MoodAnalysisNotifier(this._repository) : super(MoodAnalysisState.initial());

  /// Fetches daily mood statistics for the given date range and mood filter
  Future<void> fetchDailyMoodStats({
    required BuildContext context,
    required DateTime startDate,
    required DateTime endDate,
    required String moodFilter,
  }) async {
    // Set loading state
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      // Convert dates to the required format (YYYY-MM-DD)
      final formattedStartDate = "${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}";
      final formattedEndDate = "${endDate.year}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}";

      // Convert mood filter to moodId
      int moodId = 0; // Default: 'Todos'
      switch (moodFilter) {
        case 'Feliz':
          moodId = 1;
          break;
        case 'Motivado':
          moodId = 2;
          break;
        case 'Tranquilo':
          moodId = 3;
          break;
        case 'Estresado':
          moodId = 4;
          break;
        case 'Enojado':
          moodId = 5;
          break;
        default:
          moodId = 0; // 'Todos'
      }

      // Call the repository
      final result = await _repository.getDailyMoodStats(
        startDate: formattedStartDate,
        endDate: formattedEndDate,
        moodId: moodId,
      );

      // Update state with the fetched data
      state = state.copyWith(
        isLoading: false,
        dailyTopMoods: result['dailyTopMoods'] as List<DailyMoodStats>,
        moodPercentages: result['moodPercentages'] as List<MoodPercentage>,
      );
    } on UnauthorizedException catch (e) {
      developer.log('UnauthorizedException caught in fetchDailyMoodStats: ${e.message}', name: 'MoodAnalysisProviders');
      
      // Navigate to login screen
      NavigationService.instance.navigateToLogin();
      
      // Update state with error
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Sesión expirada. Por favor, inicia sesión nuevamente.',
      );
    } catch (e) {
      // Update state with error
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Fetches daily mood full statistics paginated from the API
  Future<void> fetchDailyMoodFullStatsPaginated() async {
    // Set loading state for full stats
    state = state.copyWith(isLoadingFullStats: true, fullStatsErrorMessage: null);

    try {
      // Call the repository method
      final result = await _repository.getDailyMoodFullStatsPaginated();

      // Update state with the fetched data
      state = state.copyWith(
        isLoadingFullStats: false,
        dailyMoodFullStats: result,
      );
    } on UnauthorizedException catch (e) {
      developer.log('UnauthorizedException caught in fetchDailyMoodFullStatsPaginated: ${e.message}', name: 'MoodAnalysisProviders');
      
      // Navigate to login screen
      NavigationService.instance.navigateToLogin();
      
      // Update state with error
      state = state.copyWith(
        isLoadingFullStats: false,
        fullStatsErrorMessage: 'Sesión expirada. Por favor, inicia sesión nuevamente.',
      );
    } catch (e) {
      // Update state with error
      state = state.copyWith(
        isLoadingFullStats: false,
        fullStatsErrorMessage: e.toString(),
      );
    }
  }
}

/// Provider for the mood analysis state
final moodAnalysisProvider = StateNotifierProvider<MoodAnalysisNotifier, MoodAnalysisState>((ref) {
  final repository = ref.watch(moodAnalysisRepositoryProvider);
  return MoodAnalysisNotifier(repository);
});
