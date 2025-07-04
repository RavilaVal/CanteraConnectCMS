/// Represents a department entity
class Department {
  /// The unique identifier for the department
  final int id;
  
  /// The name of the department
  final String name;

  /// Creates a new Department instance
  const Department({
    required this.id,
    required this.name,
  });

  /// Creates a Department from a JSON map
  factory Department.fromJson(Map<String, dynamic> json) {
    return Department(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }

  /// Converts this Department to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }

  @override
  String toString() => 'Department(id: $id, name: $name)';
}
