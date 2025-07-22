/// Represents the statistics for an emotion
class EmotionStats {
  /// The mood name (e.g., "Feliz", "Motivado", "Tranquilo", "Estresado", "Enojado")
  final String mood;
  
  /// The percentage of users with this emotion
  final double percentage;
  
  /// The count of users with this emotion
  final int count;
  
  /// The score associated with this emotion
  final int score;

  /// Creates a new [EmotionStats] instance
  const EmotionStats({
    required this.mood,
    required this.percentage,
    required this.count,
    required this.score,
  });

  /// Creates an [EmotionStats] from a JSON map
  factory EmotionStats.fromJson(Map<String, dynamic> json) {
    return EmotionStats(
      mood: json['mood'] as String,
      percentage: json['percentage'] as double,
      count: json['count'] as int,
      score: json['score'] as int,
    );
  }

  /// Converts this [EmotionStats] to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'mood': mood,
      'percentage': percentage,
      'count': count,
      'score': score,
    };
  }
}
