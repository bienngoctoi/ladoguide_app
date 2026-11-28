import 'package:flutter/material.dart';
import '../../../../core/design/app_design.dart';
import '../helpers/catalog_helpers.dart';
import '../widgets/catalog_detail_view.dart';
import '../bloc/catalog_detail_event.dart';
import '../widgets/place_card.dart';

class PlaceCollectionPage extends StatelessWidget {
  const PlaceCollectionPage({super.key, this.premium = false});
  final bool premium;
  @override
  Widget build(BuildContext context) => LadoPage(
    title: premium ? 'Địa điểm premium' : 'Địa điểm nổi bật',
    child: CatalogDetailView(
      resource: premium
          ? CatalogDetailResource.premiumPlaces
          : CatalogDetailResource.featuredPlaces,
      builder: (context, raw) {
        final places = records(raw, ['places']);
        return places.isEmpty
            ? const LadoEmpty(title: 'Chưa có địa điểm trong bộ sưu tập này')
            : ListView(
                padding: const EdgeInsets.all(20),
                children: places
                    .map((place) => PlaceCard(place: place))
                    .toList(),
              );
      },
    ),
  );
}
