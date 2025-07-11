import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../../data/repositories/dashboard_repository.dart';
import '../../domain/entities/emotion_stats.dart';

/// Provider for the dashboard repository
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository();
});

/// Provider for today's top mood data
/// 
/// Fetches the top mood from the API and provides it as an AsyncValue
final todayTopMoodProvider = FutureProvider.autoDispose<EmotionStats>((ref) async {
  // Usamos un completer para asegurarnos de que la operación asíncrona se complete
  final completer = Completer<EmotionStats>();
  
  // Obtenemos el repositorio
  final repository = ref.read(dashboardRepositoryProvider);
  
  // Ejecutamos la consulta en un Future.microtask para asegurar que se ejecute después de que el widget se haya construido
  Future.microtask(() async {
    try {
      final result = await repository.getTodayTopMood();
      if (!completer.isCompleted) {
        completer.complete(result);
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
    // Invalidamos el provider para forzar una recarga
    ref.invalidate(todayTopMoodProvider);
    // Esperamos a que se complete la carga
    return ref.read(todayTopMoodProvider.future);
  };
});
