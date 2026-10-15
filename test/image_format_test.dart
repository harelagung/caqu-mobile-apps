import 'dart:typed_data';

import 'package:caqu/features/receipt/domain/image_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('detectImageMimeType', () {
    test('recognises a JPEG header', () {
      final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00]);
      expect(detectImageMimeType(bytes), 'image/jpeg');
    });

    test('recognises a PNG header', () {
      final bytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
      expect(detectImageMimeType(bytes), 'image/png');
    });

    test('recognises a WebP header', () {
      final bytes = Uint8List.fromList([
        0x52,
        0x49,
        0x46,
        0x46,
        0x10,
        0x00,
        0x00,
        0x00,
        0x57,
        0x45,
        0x42,
        0x50,
      ]);
      expect(detectImageMimeType(bytes), 'image/webp');
    });

    test('rejects a HEIC header', () {
      final bytes = Uint8List.fromList([
        0x00,
        0x00,
        0x00,
        0x18,
        0x66,
        0x74,
        0x79,
        0x70,
        0x68,
        0x65,
        0x69,
        0x63,
      ]);
      expect(detectImageMimeType(bytes), isNull);
    });

    test('rejects a GIF header', () {
      final bytes = Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x39, 0x61]);
      expect(detectImageMimeType(bytes), isNull);
    });

    test('rejects an empty list', () {
      expect(detectImageMimeType(Uint8List(0)), isNull);
    });

    test('rejects a list shorter than any header', () {
      expect(detectImageMimeType(Uint8List.fromList([0xFF, 0xD8])), isNull);
    });

    test('ignores a jpg name on non-image bytes', () {
      final bytes = Uint8List.fromList([0x00, 0x01, 0x02, 0x03]);
      expect(detectImageMimeType(bytes), isNull);
    });
  });
}
