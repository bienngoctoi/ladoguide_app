import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/home/data/models/destination_model.dart';

void main() {
  test('missing optional fields stay unknown instead of creating facts', () {
    final destination = DestinationModel.fromJson({'id': 1, 'title': 'Đà Lạt'});

    expect(destination.imageUrl, isNull);
    expect(destination.rating, isNull);
    expect(destination.price, isNull);
    expect(destination.currency, isNull);
  });

  test('parses numeric strings and preserves explicit zero values', () {
    final destination = DestinationModel.fromJson({
      'id': '12',
      'name': ' Hồ Xuân Hương ',
      'average_rating': '0',
      'price': '120.50',
      'currency': ' usd ',
      'thumbnail': ' ',
    });

    expect(destination.id, 12);
    expect(destination.name, 'Hồ Xuân Hương');
    expect(destination.rating, 0);
    expect(destination.price, 120.5);
    expect(destination.currency, 'USD');
    expect(destination.imageUrl, isNull);
  });

  test('invalid optional numbers are not shown as ratings or free prices', () {
    final destination = DestinationModel.fromJson({
      'id': 1,
      'title': 'Địa điểm',
      'average_rating': 'NaN',
      'price': -10,
    });
    expect(destination.rating, isNull);
    expect(destination.price, isNull);
    expect(
      DestinationModel.fromJson({
        'id': 2,
        'title': 'Khác',
        'average_rating': 6,
      }).rating,
      isNull,
    );
  });

  test('rejects missing identity rather than inventing id zero', () {
    for (final json in <Map<String, dynamic>>[
      {'title': 'Đà Lạt'},
      {'id': 1},
      {'id': 1.5, 'title': 'Đà Lạt'},
    ]) {
      expect(() => DestinationModel.fromJson(json), throwsFormatException);
    }
  });
}
