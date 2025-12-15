import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/collaborator_service.dart';
import '../../data/services/department_service.dart';
import '../../data/services/project_service.dart';
import '../../data/services/dia_inhabil_service.dart';
import '../../domain/entities/collaborator.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/project.dart';
import '../../domain/entities/project_member.dart';
import '../../domain/entities/dia_inhabil.dart';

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

final collaboratorsListProvider = FutureProvider<List<MapEntry<int, String>>>((ref) async {
  final service = ref.read(collaboratorServiceProvider);
  return service.getCollaboratorsList();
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

final departmentServiceProvider = Provider<DepartmentService>((ref) {
  return DepartmentService();
});

final departmentsProvider = FutureProvider<List<Department>>((ref) async {
  final service = ref.read(departmentServiceProvider);
  return service.getDepartments();
});

final createDepartmentProvider = Provider<Future<void> Function(Department department)>((ref) {
  final service = ref.read(departmentServiceProvider);
  return (department) => service.createDepartment(department: department);
});

final updateDepartmentProvider = Provider<Future<void> Function(Department department)>((ref) {
  final service = ref.read(departmentServiceProvider);
  return (department) => service.updateDepartment(department: department);
});

final deleteDepartmentProvider = Provider<Future<void> Function(int id)>((ref) {
  final service = ref.read(departmentServiceProvider);
  return (id) => service.deleteDepartment(id: id);
});

final projectServiceProvider = Provider<ProjectService>((ref) {
  return ProjectService();
});

final projectsProvider = FutureProvider<List<Project>>((ref) async {
  final service = ref.read(projectServiceProvider);
  return service.getProjects();
});

final createProjectProvider = Provider<Future<void> Function(Project project)>((ref) {
  final service = ref.read(projectServiceProvider);
  return (project) => service.createProject(project: project);
});

final updateProjectProvider = Provider<Future<void> Function(Project project)>((ref) {
  final service = ref.read(projectServiceProvider);
  return (project) => service.updateProject(project: project);
});

final deleteProjectProvider = Provider<Future<void> Function(int id)>((ref) {
  final service = ref.read(projectServiceProvider);
  return (id) => service.deleteProject(id: id);
});

final addProjectMemberProvider = Provider<Future<void> Function(ProjectMember member)>((ref) {
  final service = ref.read(projectServiceProvider);
  return (member) => service.addProjectMember(member: member);
});

final updateProjectMemberProvider = Provider<Future<void> Function(ProjectMember member)>((ref) {
  final service = ref.read(projectServiceProvider);
  return (member) => service.updateProjectMember(member: member);
});

final deleteProjectMemberProvider = Provider<Future<void> Function(int id)>((ref) {
  final service = ref.read(projectServiceProvider);
  return (id) => service.deleteProjectMember(id: id);
});

final diaInhabilServiceProvider = Provider<DiaInhabilService>((ref) {
  return DiaInhabilService();
});

final diasInhabilesProvider = FutureProvider<List<DiaInhabil>>((ref) async {
  final service = ref.read(diaInhabilServiceProvider);
  return service.getDiasInhabiles();
});

final createDiaInhabilProvider = Provider<Future<void> Function(DiaInhabil diaInhabil)>((ref) {
  final service = ref.read(diaInhabilServiceProvider);
  return (diaInhabil) => service.createDiaInhabil(diaInhabil: diaInhabil);
});

final updateDiaInhabilProvider = Provider<Future<void> Function(DiaInhabil diaInhabil)>((ref) {
  final service = ref.read(diaInhabilServiceProvider);
  return (diaInhabil) => service.updateDiaInhabil(diaInhabil: diaInhabil);
});

final deleteDiaInhabilProvider = Provider<Future<void> Function(int id)>((ref) {
  final service = ref.read(diaInhabilServiceProvider);
  return (id) => service.deleteDiaInhabil(id: id);
});
