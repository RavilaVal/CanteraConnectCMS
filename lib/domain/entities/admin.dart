/// Modelo de datos para los administradores
class Admin {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String role;
  final DateTime registrationDate;
  final DateTime? lastAccess;
  final bool isActive;

  Admin({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
    required this.registrationDate,
    this.lastAccess,
    required this.isActive,
  });

  String get fullName => '$firstName $lastName';
}