import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/vacation_request_service.dart';
import '../../domain/entities/vacation_request.dart';

final vacationRequestServiceProvider = Provider<VacationRequestService>((ref) {
  return VacationRequestService();
});

final vacationRequestsProvider = FutureProvider<List<VacationRequest>>((ref) async {
  final service = ref.read(vacationRequestServiceProvider);
  return await service.getVacationRequests();
});

final vacationRequestsNotifierProvider = 
    StateNotifierProvider<VacationRequestsNotifier, AsyncValue<List<VacationRequest>>>((ref) {
  final service = ref.read(vacationRequestServiceProvider);
  return VacationRequestsNotifier(service);
});

class VacationRequestsNotifier extends StateNotifier<AsyncValue<List<VacationRequest>>> {
  final VacationRequestService _service;

  VacationRequestsNotifier(this._service) : super(const AsyncValue.loading()) {
    loadVacationRequests();
  }

  Future<void> loadVacationRequests() async {
    state = const AsyncValue.loading();
    try {
      final requests = await _service.getVacationRequests();
      state = AsyncValue.data(requests);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  Future<void> acceptRequest(String id) async {
    try {
      await _service.acceptVacationRequest(id);
      await loadVacationRequests(); // Refresh the list
    } catch (error) {
      // Handle error - could show a snackbar or dialog
      rethrow;
    }
  }

  Future<void> rejectRequest(String id) async {
    try {
      await _service.rejectVacationRequest(id);
      await loadVacationRequests(); // Refresh the list
    } catch (error) {
      // Handle error - could show a snackbar or dialog
      rethrow;
    }
  }

  void refresh() {
    loadVacationRequests();
  }
}
