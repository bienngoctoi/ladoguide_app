import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppText extends StatelessWidget {
  const AppText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(text, style: style);
}

class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.url,
    this.height = 160,
    this.semanticLabel,
  });

  final String? url;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final imageUrl = url?.trim();
    final uri = imageUrl == null ? null : Uri.tryParse(imageUrl);
    final validUrl =
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: validUrl
            ? CachedNetworkImage(
                imageUrl: imageUrl!,
                height: height,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (_, __) => _placeholder(context, loading: true),
                errorWidget: (_, __, ___) => _placeholder(context),
              )
            : _placeholder(context),
      ),
    );
  }

  Widget _placeholder(BuildContext context, {bool loading = false}) => SizedBox(
    height: height,
    width: double.infinity,
    child: ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: loading
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.image_not_supported_outlined),
                  SizedBox(height: 4),
                  Text('Chưa có ảnh'),
                ],
              ),
      ),
    ),
  );
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(12), child: child),
  );
}

class RatingWidget extends StatelessWidget {
  const RatingWidget({super.key, required this.rating});

  final double? rating;

  @override
  Widget build(BuildContext context) => rating == null
      ? const Text('Chưa có đánh giá')
      : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star, size: 16, color: Colors.amber),
            Text(rating!.toStringAsFixed(1)),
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
  const PriceWidget({super.key, required this.price, this.currency});

  final num? price;
  final String? currency;

  @override
  Widget build(BuildContext context) {
    final currencyCode = currency?.trim();
    if (price == null || currencyCode == null || currencyCode.isEmpty) {
      return const Text('Chưa có thông tin giá');
    }
    return Text(
      '${NumberFormat('#,##0.##', 'vi').format(price)} $currencyCode',
    );
  }
}
