import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class AppText extends StatelessWidget {
  const AppText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(text, style: style);
}

class AppImage extends StatelessWidget {
  const AppImage({super.key, required this.url, this.height = 160});

  final String url;
  final double height;

  @override
  Widget build(BuildContext context) => CachedNetworkImage(
        imageUrl: url,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
      );
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Card(child: Padding(padding: const EdgeInsets.all(12), child: child));
}

class RatingWidget extends StatelessWidget {
  const RatingWidget({super.key, required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const Icon(Icons.star, size: 16, color: Colors.amber),
          Text(rating.toStringAsFixed(1)),
        ],
      );
}

class TagWidget extends StatelessWidget {
  const TagWidget({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Chip(label: Text(text));
}

class PriceWidget extends StatelessWidget {
  const PriceWidget({super.key, required this.price});

  final num price;

  @override
  Widget build(BuildContext context) => Text('\$${price.toStringAsFixed(0)}');
}
