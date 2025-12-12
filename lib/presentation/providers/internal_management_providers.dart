import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/collaborator_service.dart';
import '../../domain/entities/collaborator.dart';

final collaboratorServiceProvider = Provider<CollaboratorService>((ref) {
  return CollaboratorService();
});

final collaboratorsProvider = FutureProvider.family<
    List<Collaborator>, ({String? query, int? departmentId})>((ref, params) async {
  final service = ref.read(collaboratorServiceProvider);
  return service.getCollaborators(query: params.query, departmentId: params.departmentId);
});

final collaboratorDepartmentsProvider = FutureProvider<List<MapEntry<int, String>>>((ref) async {
  final service = ref.read(collaboratorServiceProvider);
  return service.getDepartmentsList();
});

final createCollaboratorProvider = Provider<Future<void> Function(Collaborator collaborator)>((ref) {
  final service = ref.read(collaboratorServiceProvider);
  return (collaborator) => service.createCollaborator(collaborator: collaborator);
});

final updateCollaboratorProvider = Provider<Future<void> Function(Collaborator collaborator)>((ref) {
  final service = ref.read(collaboratorServiceProvider);
  return (collaborator) => service.updateCollaborator(collaborator: collaborator);
});

final deleteCollaboratorProvider = Provider<Future<void> Function(int id)>((ref) {
  final service = ref.read(collaboratorServiceProvider);
  return (id) => service.deleteCollaborator(id: id);
});
