/// Modelo de datos para los trabajadores
class Worker {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final int departmentId;
  final String departmentName;
  final DateTime registrationDate;
  final DateTime? lastAccess;
  final bool isActive;

  Worker({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.departmentId,
    required this.departmentName,
    required this.registrationDate,
    this.lastAccess,
    required this.isActive,
  });

  String get fullName => '$firstName $lastName';
}
