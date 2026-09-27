import 'dart:io';

import 'package:caqu/core/utils/app_version.dart';
import 'package:flutter_test/flutter_test.dart';

/// `flutter test` compiles without `FLUTTER_BUILD_NAME`, so the constants resolve to their
/// `defaultValue`. A release build reads the same line out of pubspec, and a drift between the two
/// would show a caption that disagrees with the packaged app.
void main() {
  final declared = RegExp(
    r'^version:\s*(\S+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1)!;

  test('the version name and number match pubspec', () {
    final parts = declared.split('+');
    expect(appVersionName, parts.first);
    expect(appVersionNumber, parts.length > 1 ? parts[1] : '0');
  });

  test('the caption is the pubspec version in Indonesian', () {
    expect(appVersionLabel, 'Versi $declared');
  });
}
