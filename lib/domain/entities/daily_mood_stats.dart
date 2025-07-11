/// Represents the daily mood statistics for a specific date
class DailyMoodStats {
  /// The date for which the mood statistics are recorded
  final String date;
  
  /// The mood value for the day (integer representing the mood type)
  final double mood;

  /// Creates a new [DailyMoodStats] instance
  const DailyMoodStats({
    required this.date,
    required this.mood,
  });

  static const Map<String, double> moodMap = {
    'Feliz': 1.0,
    'Motivado': 2.0,
    'Tranquilo': 3.0,
    'Estresado': 4.0,
    'Enojado': 5.0,
    '': 1.0,
  };

  /// Creates a [DailyMoodStats] from a JSON map
  factory DailyMoodStats.fromJson(Map<String, dynamic> json) {
    final moodStr = json['mood'] as String;
    return DailyMoodStats(
      date: json['date'] as String,
      mood: moodMap[moodStr] ?? 0.0,
    );
  }

  /// Converts this [DailyMoodStats] to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'mood': mood,
    };
  }
}
