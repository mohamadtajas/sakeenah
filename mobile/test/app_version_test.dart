import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah_mobile/generated/app_version.g.dart';

void main() {
  test('generated app version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match, isNotNull, reason: 'pubspec.yaml has no version line');
    expect(
      appVersion,
      match!.group(1),
      reason:
          'Stale lib/generated/app_version.g.dart: '
          'run `dart run tool/generate_version.dart` in mobile/.',
    );
  });
}
