class DestinationModel {
  DestinationModel({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.rating,
    required this.price,
  });

  final int id;
  final String name;
  final String imageUrl;
  final double rating;
  final num price;

  factory DestinationModel.fromJson(Map<String, dynamic> json) {
    return DestinationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['title'] as String? ?? json['name'] as String? ?? 'Unknown',
      imageUrl: json['thumbnail'] as String? ?? 'https://picsum.photos/400/240',
      rating: (json['average_rating'] as num?)?.toDouble() ?? 4.5,
      price: (json['price'] as num?) ?? 0,
    );
  }
}
