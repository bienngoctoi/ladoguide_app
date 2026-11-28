import 'package:flutter/material.dart';
import '../../../../core/design/app_design.dart';
import '../helpers/catalog_helpers.dart';
import '../pages/place_detail_page.dart';

class PlaceCard extends StatelessWidget {
  const PlaceCard({super.key, required this.place, this.onTap});
  final Map<String, dynamic> place;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final rating = field(place, ['average_rating', 'rating']);
    final area = place['area'] is Map
        ? itemTitle(Map<String, dynamic>.from(place['area']))
        : field(place, ['address', 'area_name']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LadoCard(
        padding: EdgeInsets.zero,
        onTap:
            onTap ??
            (itemId(place).isEmpty
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PlaceDetailPage(id: itemId(place)),
                    ),
                  )),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: LadoImage(url: itemImage(place), height: 200),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    itemTitle(place),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (area.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        area,
                        style: const TextStyle(color: LadoColors.muted),
                      ),
                    ),
                  if (rating.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: LadoColors.ink,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(rating),
                          if (place['total_reviews'] != null)
                            Text(
                              ' · ${place['total_reviews']} đánh giá',
                              style: const TextStyle(color: LadoColors.muted),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
