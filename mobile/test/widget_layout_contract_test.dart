import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Pins the widget layout thresholds that the final review found too small.
void main() {
  final sizing = File(
    'android/app/src/main/kotlin/app/sakeenah/mobile/widgets/WidgetSizing.kt',
  ).readAsStringSync();

  test('the large next-prayer layout needs room for five rows', () {
    expect(sizing, contains('height >= 160 && width >= 200'));
  });

  test('the streak layout never appears in a short widget', () {
    expect(sizing, contains('width < 140 || height < 150'));
    expect(sizing, contains('width >= 220 && height >= 220'));
  });

  test('the five-row prayer times layout needs width and height', () {
    expect(sizing, contains('height >= 220 && width >= 200'));
  });
}
