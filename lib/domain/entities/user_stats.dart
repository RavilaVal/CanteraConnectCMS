/// Entity class representing user statistics from the API
class UserStats {
  /// Number of users who have published content today
  final int usersPublishedToday;
  
  /// Total number of employees in the system
  final int totalEmployees;

  /// Creates a new [UserStats] instance
  UserStats({
    required this.usersPublishedToday,
    required this.totalEmployees,
  });

  /// Creates a [UserStats] instance from a JSON map
  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      usersPublishedToday: json['usersPublishedToday'] as int,
      totalEmployees: json['totalEmployees'] as int,
    );
  }

  /// Converts this [UserStats] instance to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'usersPublishedToday': usersPublishedToday,
      'totalEmployees': totalEmployees,
    };
  }

  /// Creates a copy of this [UserStats] with the given fields replaced
  UserStats copyWith({
    int? usersPublishedToday,
    int? totalEmployees,
  }) {
    return UserStats(
      usersPublishedToday: usersPublishedToday ?? this.usersPublishedToday,
      totalEmployees: totalEmployees ?? this.totalEmployees,
    );
  }

  @override
  String toString() {
    return 'UserStats(usersPublishedToday: $usersPublishedToday, totalEmployees: $totalEmployees)';
  }
}
