class ComplaintModel {
  final int id;
  final String description;
  final String category;
  final String categoryLabel;
  final double latitude;
  final double longitude;
  final String status;
  final String statusLabel;
  final String imageUrl;
  final DateTime createdAt;

  ComplaintModel({
    required this.id,
    required this.description,
    required this.category,
    required this.categoryLabel,
    required this.latitude,
    required this.longitude,
    required this.status,
    required this.statusLabel,
    required this.imageUrl,
    required this.createdAt,
  });

  factory ComplaintModel.fromJson(Map<String, dynamic> json) {
    return ComplaintModel(
      id: json['id'] as int,
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? '',
      categoryLabel: json['category_label'] as String? ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      status: json['status'] as String? ?? '',
      statusLabel: json['status_label'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
