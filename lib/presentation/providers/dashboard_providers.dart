import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../../data/repositories/dashboard_repository.dart';
import '../../domain/entities/emotion_stats.dart';
import '../../domain/entities/daily_mood_stats.dart';
import '../../domain/entities/mood_percentage.dart';
import '../../domain/entities/user_stats.dart';
import '../../domain/exceptions/unauthorized_exception.dart';
import '../../data/services/navigation_service.dart';
import 'dart:developer' as developer;

/// Provider for the dashboard repository
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository();
});

/// Provider for today's top mood data
/// 
/// Fetches the top mood from the API and provides it as an AsyncValue
final todayTopMoodProvider = FutureProvider.autoDispose<EmotionStats?>((ref) async {
  // Usamos un completer para asegurarnos de que la operación asíncrona se complete
  final completer = Completer<EmotionStats?>();
  
  // Obtenemos el repositorio
  final repository = ref.read(dashboardRepositoryProvider);
  
  // Ejecutamos la consulta en un Future.microtask para asegurar que se ejecute después de que el widget se haya construido
  Future.microtask(() async {
    try {
      final result = await repository.getTodayTopMood();
      // El resultado puede ser null cuando no hay datos para hoy
      if (!completer.isCompleted) {
        completer.complete(result); // result puede ser null
      }
    } on UnauthorizedException catch (e) {
      developer.log('UnauthorizedException caught in todayTopMoodProvider: ${e.message}', name: 'DashboardProviders');
      
      // Navigate to login screen
      NavigationService.instance.navigateToLogin();
      
      // Complete with null instead of error to avoid UI crashes
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    } catch (e) {
      if (!completer.isCompleted) {
        completer.completeError(e);
      }
    }
  });
  
  // Agregamos un callback para cuando el provider sea desechado
  ref.onDispose(() {
    if (!completer.isCompleted) {
      completer.completeError(Exception('Provider disposed'));
    }
  });
  
  return completer.future;
});

/// Provider for the last 30 days mood data
/// 
/// Fetches the mood data for the last 30 days from the API and provides it as an AsyncValue
final last30DaysMoodProvider = FutureProvider.autoDispose<List<DailyMoodStats>>((ref) async {
  // Usamos un completer para asegurarnos de que la operación asíncrona se complete
  final completer = Completer<List<DailyMoodStats>>();
  
  // Obtenemos el repositorio
  final repository = ref.read(dashboardRepositoryProvider);
  
  // Ejecutamos la consulta en un Future.microtask para asegurar que se ejecute después de que el widget se haya construido
  Future.microtask(() async {
    try {
      final result = await repository.getTopMoodsLast30Days();
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    } on UnauthorizedException catch (e) {
      developer.log('UnauthorizedException caught in last30DaysMoodProvider: ${e.message}', name: 'DashboardProviders');
      
      // Navigate to login screen
      NavigationService.instance.navigateToLogin();
      
      // Complete with empty list instead of error to avoid UI crashes
      if (!completer.isCompleted) {
        completer.complete([]);
      }
    } catch (e) {
      if (!completer.isCompleted) {
        completer.completeError(e);
      }
    }
  });
  
  // Agregamos un callback para cuando el provider sea desechado
  ref.onDispose(() {
    if (!completer.isCompleted) {
      completer.completeError(Exception('Provider disposed'));
    }
  });
  
  return completer.future;
});

/// Provider for today's mood percentage data
/// 
/// Fetches the mood percentage data from the API and provides it as an AsyncValue
final todayMoodPercentageProvider = FutureProvider.autoDispose<List<MoodPercentage>>((ref) async {
  // Usamos un completer para asegurarnos de que la operación asíncrona se complete
  final completer = Completer<List<MoodPercentage>>();
  
  // Obtenemos el repositorio
  final repository = ref.read(dashboardRepositoryProvider);
  
  // Ejecutamos la consulta en un Future.microtask para asegurar que se ejecute después de que el widget se haya construido
  Future.microtask(() async {
    try {
      final result = await repository.getTodayMoodPercentage();
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    } on UnauthorizedException catch (e) {
      developer.log('UnauthorizedException caught in todayMoodPercentageProvider: ${e.message}', name: 'DashboardProviders');
      
      // Navigate to login screen
      NavigationService.instance.navigateToLogin();
      
      // Complete with empty list instead of error to avoid UI crashes
      if (!completer.isCompleted) {
        completer.complete([]);
      }
    } catch (e) {
      if (!completer.isCompleted) {
        completer.completeError(e);
      }
    }
  });
  
  // Agregamos un callback para cuando el provider sea desechado
  ref.onDispose(() {
    if (!completer.isCompleted) {
      completer.completeError(Exception('Provider disposed'));
    }
  });
  
  return completer.future;
});

/// Provider for today's user statistics data
/// 
/// Fetches the user statistics data from the API and provides it as an AsyncValue
final todayUserStatsProvider = FutureProvider.autoDispose<UserStats>((ref) async {
  // Usamos un completer para asegurarnos de que la operación asíncrona se complete
  final completer = Completer<UserStats>();
  
  // Obtenemos el repositorio
  final repository = ref.read(dashboardRepositoryProvider);
  
  // Ejecutamos la consulta en un Future.microtask para asegurar que se ejecute después de que el widget se haya construido
  Future.microtask(() async {
    try {
      final result = await repository.getTodayUserStats();
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    } on UnauthorizedException catch (e) {
      developer.log('UnauthorizedException caught in todayUserStatsProvider: ${e.message}', name: 'DashboardProviders');
      
      // Navigate to login screen
      NavigationService.instance.navigateToLogin();
      
      // Complete with default UserStats instead of error to avoid UI crashes
      if (!completer.isCompleted) {
        completer.complete(UserStats(usersPublishedToday: 0, totalEmployees: 0));
      }
    } catch (e) {
      if (!completer.isCompleted) {
        completer.completeError(e);
      }
    }
  });
  
  // Agregamos un callback para cuando el provider sea desechado
  ref.onDispose(() {
    if (!completer.isCompleted) {
      completer.completeError(Exception('Provider disposed'));
    }
  });
  
  return completer.future;
});

/// Provider para refrescar manualmente los datos del estado de ánimo
final refreshTopMoodProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    // Invalidamos los providers para forzar una recarga
    ref.invalidate(todayTopMoodProvider);
    ref.invalidate(last30DaysMoodProvider);
    ref.invalidate(todayMoodPercentageProvider);
    ref.invalidate(todayUserStatsProvider);
    
    // Esperamos a que se complete la carga de todos
    await Future.wait([
      ref.read(todayTopMoodProvider.future),
      ref.read(last30DaysMoodProvider.future),
      ref.read(todayMoodPercentageProvider.future),
      ref.read(todayUserStatsProvider.future),
    ]);
  };
});
