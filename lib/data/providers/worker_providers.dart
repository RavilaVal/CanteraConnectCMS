import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/worker_repository.dart';
import '../../domain/entities/worker.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/paginated_response.dart';

// Provider for the WorkerRepository instance
final workerRepositoryProvider = Provider<WorkerRepository>((ref) {
  return WorkerRepository();
});

// Provider for the paginated worker response
final workersPaginatedProvider = FutureProvider.family<PaginatedResponse<Worker>, ({int page, int pageSize, String? query, int? departmentId})>(
  (ref, params) async {
    final repository = ref.watch(workerRepositoryProvider);
    return repository.getWorkers(page: params.page, pageSize: params.pageSize, query: params.query, departmentId: params.departmentId);
  },
);

// Provider for the worker list (backward compatibility - extracts data from paginated response)
final workersProvider = FutureProvider.family<List<Worker>, ({int page, int pageSize, String? query, int? departmentId})>(
  (ref, params) async {
    final paginatedResponse = await ref.watch(workersPaginatedProvider(params).future);
    return paginatedResponse.data;
  },
);

// Provider for the departments list
final departmentsProvider = FutureProvider<List<Department>>(
  (ref) async {
    final repository = ref.watch(workerRepositoryProvider);
    return repository.getDepartments();
  },
);

// Provider for adding a new worker
final addWorkerProvider = Provider<Future<Map<String, dynamic>> Function({
  required String firstName,
  required String lastName,
  required String email,
  required bool autogeneratePassword,
  String? password,
  required int departmentId,
})>(
  (ref) {
    final repository = ref.watch(workerRepositoryProvider);
    
    return ({
      required String firstName,
      required String lastName,
      required String email,
      required bool autogeneratePassword,
      String? password,
      required int departmentId,
    }) async {
      return repository.addWorker(
        firstName: firstName,
        lastName: lastName,
        email: email,
        autogeneratePassword: autogeneratePassword,
        password: password,
        departmentId: departmentId,
      );
    };
  },
);

// Provider for updating an existing worker
final updateWorkerProvider = Provider<Future<Map<String, dynamic>> Function({
  required int id,
  required String firstName,
  required String lastName,
  required String email,
  required String status,
  required int departmentId,
})>(
  (ref) {
    final repository = ref.watch(workerRepositoryProvider);
    
    return ({
      required int id,
      required String firstName,
      required String lastName,
      required String email,
      required String status,
      required int departmentId,
    }) async {
      return repository.updateWorker(
        id: id,
        firstName: firstName,
        lastName: lastName,
        email: email,
        status: status,
        departmentId: departmentId,
      );
    };
  },
);

// Provider for deleting a worker
final deleteWorkerProvider = Provider<Future<Map<String, dynamic>> Function({
  required int id,
})>(
  (ref) {
    final repository = ref.watch(workerRepositoryProvider);
    
    return ({
      required int id,
    }) async {
      return repository.deleteWorker(id: id);
    };
  },
);

// Provider for updating a worker's password
final updateWorkerPasswordProvider = Provider<Future<Map<String, dynamic>> Function({
  required int id,
  required bool autogeneratePassword,
  String? password,
})>(
  (ref) {
    final repository = ref.watch(workerRepositoryProvider);
    
    return ({
      required int id,
      required bool autogeneratePassword,
      String? password,
    }) async {
      return repository.updateWorkerPassword(
        id: id,
        autogeneratePassword: autogeneratePassword,
        password: password,
      );
    };
  },
);
