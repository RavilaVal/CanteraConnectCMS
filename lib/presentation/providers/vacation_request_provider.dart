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

final acceptedVacationRequestsProvider = FutureProvider<List<VacationRequest>>((ref) async {
  final service = ref.read(vacationRequestServiceProvider);
  return await service.getAcceptedVacationRequests();
});

final vacationRequestsNotifierProvider = 
    StateNotifierProvider<VacationRequestsNotifier, AsyncValue<List<VacationRequest>>>((ref) {
  final service = ref.read(vacationRequestServiceProvider);
  return VacationRequestsNotifier(service);
});

final acceptedVacationRequestsNotifierProvider = 
    StateNotifierProvider<AcceptedVacationRequestsNotifier, AsyncValue<List<VacationRequest>>>((ref) {
  final service = ref.read(vacationRequestServiceProvider);
  return AcceptedVacationRequestsNotifier(service);
});

final allVacationRequestsNotifierProvider = 
    StateNotifierProvider<AllVacationRequestsNotifier, AsyncValue<List<VacationRequest>>>((ref) {
  final service = ref.read(vacationRequestServiceProvider);
  return AllVacationRequestsNotifier(service);
});

final rejectedVacationRequestsNotifierProvider = 
    StateNotifierProvider<RejectedVacationRequestsNotifier, AsyncValue<List<VacationRequest>>>((ref) {
  final service = ref.read(vacationRequestServiceProvider);
  return RejectedVacationRequestsNotifier(service);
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

  Future<void> acceptRequest(String id, {String motivoRechazo = ''}) async {
    try {
      await _service.acceptVacationRequest(id, motivoRechazo: motivoRechazo);
      await loadVacationRequests(); // Refresh the list
    } catch (error) {
      // Handle error - could show a snackbar or dialog
      rethrow;
    }
  }

  Future<void> rejectRequest(String id, {String motivoRechazo = ''}) async {
    try {
      await _service.rejectVacationRequest(id, motivoRechazo: motivoRechazo);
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

class AcceptedVacationRequestsNotifier extends StateNotifier<AsyncValue<List<VacationRequest>>> {
  final VacationRequestService _service;

  AcceptedVacationRequestsNotifier(this._service) : super(const AsyncValue.loading()) {
    loadAcceptedVacationRequests();
  }

  Future<void> loadAcceptedVacationRequests() async {
    state = const AsyncValue.loading();
    try {
      final requests = await _service.getAcceptedVacationRequests();
      state = AsyncValue.data(requests);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  void refresh() {
    loadAcceptedVacationRequests();
  }
}

class AllVacationRequestsNotifier extends StateNotifier<AsyncValue<List<VacationRequest>>> {
  final VacationRequestService _service;

  AllVacationRequestsNotifier(this._service) : super(const AsyncValue.loading()) {
    loadAllVacationRequests();
  }

  Future<void> loadAllVacationRequests() async {
    state = const AsyncValue.loading();
    try {
      final requests = await _service.getAllVacationRequests();
      state = AsyncValue.data(requests);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  void refresh() {
    loadAllVacationRequests();
  }
}

class RejectedVacationRequestsNotifier extends StateNotifier<AsyncValue<List<VacationRequest>>> {
  final VacationRequestService _service;

  RejectedVacationRequestsNotifier(this._service) : super(const AsyncValue.loading()) {
    loadRejectedVacationRequests();
  }

  Future<void> loadRejectedVacationRequests() async {
    state = const AsyncValue.loading();
    try {
      final requests = await _service.getRejectedVacationRequests();
      state = AsyncValue.data(requests);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  void refresh() {
    loadRejectedVacationRequests();
  }
}
