import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/core/widgets/components/display.dart';

void main() {
  testWidgets('unknown images, ratings and prices use factual empty states', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AppImage(url: null),
              RatingWidget(rating: null),
              PriceWidget(price: 100),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Chưa có ảnh'), findsOneWidget);
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(find.text('Chưa có đánh giá'), findsOneWidget);
    expect(find.text('Chưa có thông tin giá'), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);
  });

  testWidgets(
    'image download failure shows a placeholder; prices keep decimals and currency',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppImage(url: 'https://images.example/place.jpg'),
                PriceWidget(price: 12.5, currency: 'USD'),
              ],
            ),
          ),
        ),
      );
      final image = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      final imageContext = tester.element(find.byType(CachedNetworkImage));
      final errorWidget = image.errorWidget!(
        imageContext,
        image.imageUrl,
        Exception('Offline'),
      );
      expect(find.text('12,5 USD'), findsOneWidget);

      await tester.pumpWidget(MaterialApp(home: Scaffold(body: errorWidget)));
      expect(find.text('Chưa có ảnh'), findsOneWidget);
    },
  );
}
