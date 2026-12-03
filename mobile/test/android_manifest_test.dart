import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the release manifest can reach EveryAyah', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    // Debug/profile manifests add INTERNET themselves, which previously hid
    // the fact that release builds could not stream audio.
    expect(manifest, contains('android.permission.INTERNET'));
  });

  test('next prayer widget ships small, medium and large layouts', () {
    final info = File(
      'android/app/src/main/res/xml/widget_next_prayer_info.xml',
    ).readAsStringSync();
    expect(info, contains('widget_next_prayer_small'));
    expect(info, contains('android:resizeMode="horizontal|vertical"'));
    expect(info, contains('android:minWidth="150dp"'));
  });

  test('prayer times widget ships a small layout', () {
    final info = File(
      'android/app/src/main/res/xml/widget_prayer_times_info.xml',
    ).readAsStringSync();
    expect(info, contains('widget_prayer_times_small'));
    expect(info, contains('android:minHeight="80dp"'));
  });

  test('streak widget ships small and large layouts', () {
    final info = File(
      'android/app/src/main/res/xml/widget_streak_info.xml',
    ).readAsStringSync();
    expect(info, contains('widget_streak_small'));
    expect(info, contains('android:minWidth="110dp"'));
  });

  test('https links can be opened for source attribution', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifest, contains('android.intent.action.VIEW'));
    expect(manifest, contains('android:scheme="https"'));
  });
}
