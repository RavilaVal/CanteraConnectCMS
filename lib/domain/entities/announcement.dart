class Announcement {
  final String id;
  final String title;
  final String content;
  final DateTime publishDate;
  final String? imageUrl;
  
  Announcement({
    required this.id,
    required this.title,
    required this.content,
    required this.publishDate,
    this.imageUrl,
  });
  
  Announcement copy() {
    return Announcement(
      id: id,
      title: title,
      content: content,
      publishDate: publishDate,
      imageUrl: imageUrl,
    );
  }
  
  Announcement copyWith({
    String? title,
    String? content,
    DateTime? publishDate,
    String? imageUrl,
  }) {
    return Announcement(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      publishDate: publishDate ?? this.publishDate,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}
