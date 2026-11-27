import '../../domain/entities/destination.dart';

class DestinationModel extends Destination {
  const DestinationModel({
    required super.id,
    required super.name,
    super.imageUrl,
    super.rating,
    super.price,
    super.currency,
  });

  factory DestinationModel.fromJson(Map<String, dynamic> json) {
    final rawId = _number(json['id']);
    final name = _text(json['title']) ?? _text(json['name']);
    if (rawId == null || rawId <= 0 || rawId != rawId.toInt() || name == null) {
      throw const FormatException('Destination requires a valid id and name');
    }
    final rating = _number(json['average_rating'])?.toDouble();
    final price = _number(json['price']);
    return DestinationModel(
      id: rawId.toInt(),
      name: name,
      imageUrl: _text(json['thumbnail']),
      rating: rating != null && rating >= 0 && rating <= 5 ? rating : null,
      price: price != null && price >= 0 ? price : null,
      currency: _text(json['currency'])?.toUpperCase(),
    );
  }

  static String? _text(dynamic value) {
    if (value is! String || value.trim().isEmpty) return null;
    return value.trim();
  }

  static num? _number(dynamic value) {
    final number = value is num
        ? value
        : value is String
        ? num.tryParse(value)
        : null;
    return number != null && number.isFinite ? number : null;
  }
}
