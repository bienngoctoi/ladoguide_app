class Destination {
  const Destination({
    required this.id,
    required this.name,
    this.imageUrl,
    this.rating,
    this.price,
    this.currency,
  });

  final int id;
  final String name;
  final String? imageUrl;
  final double? rating;
  final num? price;
  final String? currency;
}
