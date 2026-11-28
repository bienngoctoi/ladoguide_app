import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final files = Directory('lib/features')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));

  test('feature layers preserve the authentication dependency direction', () {
    final violations = <String>[];
    final imports = RegExp(r'''(?:import|export)\s+['"]([^'"]+)['"]''');
    for (final file in files) {
      final path = file.path.replaceAll('\\', '/');
      final content = file.readAsStringSync();
      for (final match in imports.allMatches(content)) {
        final target = match.group(1)!;
        final resolved = target.startsWith('package:ladoguide_app/')
            ? 'lib/${target.substring('package:ladoguide_app/'.length)}'
            : file.uri.resolve(target).path;
        if (path.contains('/domain/') &&
            (resolved.contains('/data/') ||
                resolved.contains('/presentation/') ||
                target.startsWith('package:flutter/') ||
                target.startsWith('package:dio/') ||
                target.startsWith('package:retrofit/'))) {
          violations.add('$path: domain depends on $target');
        }
        if (path.contains('/presentation/') &&
            (resolved.contains('/data/') ||
                target.startsWith('package:dio/') ||
                target.startsWith('package:retrofit/'))) {
          violations.add('$path: presentation depends on $target');
        }
        if (path.contains('/data/') && resolved.contains('/presentation/')) {
          violations.add('$path: data depends on $target');
        }
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('every feature bloc separates its events and state', () {
    for (final file in files.where(
      (file) => file.path.endsWith('_bloc.dart'),
    )) {
      final prefix = file.path.substring(
        0,
        file.path.length - '_bloc.dart'.length,
      );
      expect(
        File('${prefix}_event.dart').existsSync(),
        isTrue,
        reason: file.path,
      );
      expect(
        File('${prefix}_state.dart').existsSync(),
        isTrue,
        reason: file.path,
      );
    }
  });
}
