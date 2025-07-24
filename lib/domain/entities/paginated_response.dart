/// Generic paginated response wrapper
/// 
/// Contains the data list and pagination metadata
class PaginatedResponse<T> {
  final List<T> data;
  final int totalPages;
  final int totalItems;
  final int page;

  const PaginatedResponse({
    required this.data,
    required this.totalPages,
    required this.totalItems,
    required this.page,
  });

  /// Creates a PaginatedResponse from JSON
  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    final dataList = (json['data'] as List<dynamic>)
        .map((item) => fromJsonT(item as Map<String, dynamic>))
        .toList();

    return PaginatedResponse<T>(
      data: dataList,
      totalPages: json['totalPages'] as int,
      totalItems: json['totalItems'] as int,
      page: json['page'] as int,
    );
  }

  /// Converts the PaginatedResponse to JSON
  Map<String, dynamic> toJson(Map<String, dynamic> Function(T) toJsonT) {
    return {
      'data': data.map((item) => toJsonT(item)).toList(),
      'totalPages': totalPages,
      'totalItems': totalItems,
      'page': page,
    };
  }
}
