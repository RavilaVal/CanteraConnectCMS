/// Represents the percentage of a specific mood for the day
class MoodPercentage {
  /// The mood type (e.g., 'Feliz', 'Motivado', etc.)
  final String mood;
  
  /// The percentage of this mood (0-100)
  final double percentage;

  /// Creates a new [MoodPercentage] instance
  const MoodPercentage({
    required this.mood,
    required this.percentage,
  });

  /// Creates a [MoodPercentage] from a JSON map
  factory MoodPercentage.fromJson(Map<String, dynamic> json) {
    return MoodPercentage(
      mood: json['mood'] as String,
      percentage: json['percentage'] as double,
    );
  }

  /// Converts this [MoodPercentage] to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'mood': mood,
      'percentage': percentage,
    };
  }
}
