import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/worker_repository.dart';
import '../../domain/entities/worker.dart';
import '../../domain/entities/department.dart';

// Provider for the WorkerRepository instance
final workerRepositoryProvider = Provider<WorkerRepository>((ref) {
  return WorkerRepository();
});

// Provider for the worker list with pagination state
final workersProvider = FutureProvider.family<List<Worker>, ({int page, int pageSize})>(
  (ref, params) async {
    final repository = ref.watch(workerRepositoryProvider);
    return repository.getWorkers(page: params.page, pageSize: params.pageSize);
  },
);

// Provider for the departments list
final departmentsProvider = FutureProvider<List<Department>>(
  (ref) async {
    final repository = ref.watch(workerRepositoryProvider);
    return repository.getDepartments();
  },
);
