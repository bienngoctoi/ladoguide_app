import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladoguide_app/features/explore/presentation/pages/explore_page.dart';

void main() {
  testWidgets(
    'search survives parent rebuild and content clears the device inset',
    (tester) async {
      Widget app() => MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(padding: EdgeInsets.only(top: 48)),
          child: const Scaffold(body: ExplorePage()),
        ),
      );

      await tester.pumpWidget(app());
      await tester.enterText(find.byType(TextFormField), 'Đà Lạt');
      final original = tester
          .widget<TextFormField>(find.byType(TextFormField))
          .controller;
      await tester.pumpWidget(app());
      await tester.pump();
      final rebuilt = tester
          .widget<TextFormField>(find.byType(TextFormField))
          .controller;

      expect(identical(original, rebuilt), isTrue);
      expect(rebuilt!.text, 'Đà Lạt');
      expect(
        tester.getTopLeft(find.text('Khám phá')).dy,
        greaterThanOrEqualTo(48),
      );
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );
}
