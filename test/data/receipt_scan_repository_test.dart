import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:caqu/features/receipt/data/receipt_scan_repository_http.dart';
import 'package:caqu/features/receipt/data/scan_settings_repository_shared_prefs.dart';
import 'package:caqu/features/receipt/domain/scan_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _baseUrl = 'https://scan.example.test';
const _categories = ['Makanan', 'Transport'];

Uint8List get _bytes => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0x00]);

http.Response _ok(Map<String, Object?> body) => http.Response(
  jsonEncode(body),
  200,
  headers: const {'content-type': 'application/json'},
);

http.Response _err(int status, String code) => http.Response(
  jsonEncode({
    'error': {'code': code, 'message': 'pesan'},
  }),
  status,
);

Map<String, Object?> get _full => {
  'merchant': 'Indomaret',
  'date': '2026-10-01',
  'total': 47500,
  'category_suggestion': 'Makanan',
  'currency': 'IDR',
};

void main() {
  late ScanSettingsRepositorySharedPrefs settings;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    settings = ScanSettingsRepositorySharedPrefs(SharedPreferencesAsync());
  });

  ReceiptScanRepositoryHttp makeRepo(
    MockClient client, {
    Duration timeout = const Duration(seconds: 5),
  }) => ReceiptScanRepositoryHttp(client, settings, baseUrl: _baseUrl, timeout: timeout);

  Future<dynamic> scanWith(MockClient client, {Duration? timeout}) => makeRepo(
    client,
    timeout: timeout ?? const Duration(seconds: 5),
  ).scan(bytes: _bytes, mimeType: 'image/jpeg', categories: _categories);

  group('ReceiptScanRepositoryHttp', () {
    test('returns a parsed receipt on success', () async {
      await settings.setToken('token-abc');
      http.BaseRequest? seen;
      final client = MockClient.streaming((request, bodyStream) async {
        seen = request;
        await bodyStream.toBytes();
        return http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode(_full))),
          200,
          headers: const {'content-type': 'application/json'},
        );
      });

      final receipt = await scanWith(client);

      expect(receipt.merchant, 'Indomaret');
      expect(receipt.date, DateTime(2026, 10, 1));
      expect(receipt.total, 47500);
      expect(receipt.categorySuggestion, 'Makanan');
      final multipart = seen! as http.MultipartRequest;
      expect(multipart.headers['Authorization'], 'Bearer token-abc');
      expect(multipart.files.single.field, 'image');
      expect(multipart.fields.values, contains('Makanan'));
    });

    test('treats null fields as a partial success', () async {
      await settings.setToken('token-abc');
      final client = MockClient(
        (_) async => _ok({
          'merchant': null,
          'date': null,
          'total': null,
          'category_suggestion': null,
          'currency': 'IDR',
        }),
      );

      final receipt = await scanWith(client);

      expect(receipt.merchant, isNull);
      expect(receipt.date, isNull);
      expect(receipt.total, isNull);
      expect(receipt.categorySuggestion, isNull);
      expect(receipt.items, isEmpty);
    });

    test('parses items and drops bad rows', () async {
      await settings.setToken('token-abc');
      final client = MockClient(
        (_) async => _ok({
          ..._full,
          'items': [
            {'name': 'Indomie', 'qty': 2, 'price': 3500},
            {'name': '   ', 'qty': 1, 'price': 1000},
            {'name': 'NoQty', 'qty': 0, 'price': 1000},
            {'name': 'NoPrice', 'qty': 1, 'price': 0},
            'not-an-object',
          ],
        }),
      );

      final receipt = await scanWith(client);

      expect(receipt.items.length, 1);
      expect(receipt.items.single.nama, 'Indomie');
      expect(receipt.items.single.qty, 2);
      expect(receipt.items.single.harga, 3500);
    });

    test('parses subtotal, tax, and discount', () async {
      await settings.setToken('token-abc');
      final client = MockClient(
        (_) async => _ok({..._full, 'subtotal': 208000, 'tax': 20800}),
      );

      final receipt = await scanWith(client);

      expect(receipt.subtotal, 208000);
      expect(receipt.tax, 20800);
      expect(receipt.discount, isNull);
    });

    test('treats a non-positive subtotal, tax, and discount as missing', () async {
      await settings.setToken('token-abc');
      final client = MockClient(
        (_) async => _ok({..._full, 'subtotal': 0, 'tax': -100, 'discount': '5000'}),
      );

      final receipt = await scanWith(client);

      expect(receipt.subtotal, isNull);
      expect(receipt.tax, isNull);
      expect(receipt.discount, isNull);
    });

    test('registers a device when no token is stored', () async {
      final paths = <String>[];
      final client = MockClient((request) async {
        paths.add(request.url.path);
        if (request.url.path == '/api/v1/devices') {
          return http.Response('{"device_id":"d","token":"first-token"}', 201);
        }
        return _ok(_full);
      });

      final receipt = await scanWith(client);

      expect(paths, ['/api/v1/devices', '/api/v1/receipts/scan']);
      expect(receipt.total, 47500);
      expect(await settings.getToken(), 'first-token');
    });

    test('re-registers once and retries after a 401', () async {
      await settings.setToken('stale');
      var scans = 0;
      var registers = 0;
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/devices') {
          registers++;
          return http.Response('{"device_id":"d","token":"fresh"}', 201);
        }
        scans++;
        if (scans == 1) {
          return _err(401, 'unauthenticated');
        }
        return _ok(_full);
      });

      final receipt = await scanWith(client);

      expect(receipt.total, 47500);
      expect(registers, 1);
      expect(scans, 2);
      expect(await settings.getToken(), 'fresh');
    });

    test('gives up after a second 401', () async {
      await settings.setToken('stale');
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/devices') {
          return http.Response('{"device_id":"d","token":"fresh"}', 201);
        }
        return _err(401, 'unauthenticated');
      });

      await expectLater(scanWith(client), throwsA(isA<ScanUnauthorized>()));
    });

    test('maps 413 to imageTooLarge', () async {
      await settings.setToken('token-abc');
      final client = MockClient((_) async => _err(413, 'image_too_large'));

      await expectLater(scanWith(client), throwsA(isA<ScanImageTooLarge>()));
    });

    test('maps validation_failed to invalid', () async {
      await settings.setToken('token-abc');
      final client = MockClient((_) async => _err(422, 'validation_failed'));

      await expectLater(scanWith(client), throwsA(isA<ScanInvalid>()));
    });

    test('maps not_a_receipt', () async {
      await settings.setToken('token-abc');
      final client = MockClient((_) async => _err(422, 'not_a_receipt'));

      await expectLater(scanWith(client), throwsA(isA<ScanNotAReceipt>()));
    });

    test('maps 429 to rateLimited', () async {
      await settings.setToken('token-abc');
      final client = MockClient((_) async => _err(429, 'rate_limited'));

      await expectLater(scanWith(client), throwsA(isA<ScanRateLimited>()));
    });

    test('maps 502 to server', () async {
      await settings.setToken('token-abc');
      final client = MockClient((_) async => _err(502, 'provider_error'));

      await expectLater(scanWith(client), throwsA(isA<ScanServer>()));
    });

    test('maps 504 to timeout', () async {
      await settings.setToken('token-abc');
      final client = MockClient((_) async => _err(504, 'provider_timeout'));

      await expectLater(scanWith(client), throwsA(isA<ScanTimeout>()));
    });

    test('rejects an invalid body', () async {
      await settings.setToken('token-abc');
      final garbage = MockClient((_) async => http.Response('not json{{{', 200));
      await expectLater(scanWith(garbage), throwsA(isA<ScanInvalid>()));

      final array = MockClient((_) async => http.Response('[1,2]', 200));
      await expectLater(scanWith(array), throwsA(isA<ScanInvalid>()));
    });

    test('maps a slow server to a timeout', () async {
      await settings.setToken('token-abc');
      final client = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return _ok(_full);
      });

      await expectLater(
        scanWith(client, timeout: const Duration(milliseconds: 50)),
        throwsA(isA<ScanTimeout>()),
      );
    });

    test('maps a network failure to offline', () async {
      await settings.setToken('token-abc');
      final client = MockClient((_) async => throw const SocketException('no route'));

      await expectLater(scanWith(client), throwsA(isA<ScanOffline>()));
    });

    test('treats a negative total as missing', () async {
      await settings.setToken('token-abc');
      final client = MockClient(
        (_) async => _ok({
          'merchant': 'Indomaret',
          'date': '2026-10-01',
          'total': -5,
          'category_suggestion': 'makanan',
          'currency': 'IDR',
        }),
      );

      final receipt = await scanWith(client);

      expect(receipt.total, isNull);
      expect(receipt.merchant, 'Indomaret');
      expect(receipt.categorySuggestion, 'Makanan');
    });

    test('stops an unsupported type before upload', () async {
      await settings.setToken('token-abc');
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return _ok(_full);
      });

      await expectLater(
        makeRepo(client)
            .scan(bytes: _bytes, mimeType: 'image/heic', categories: _categories),
        throwsA(isA<ScanUnsupportedFormat>()),
      );
      expect(calls, 0);
    });

    test('never exposes the token in a failure', () async {
      await settings.setToken('secret-token-abc');
      final client = MockClient((_) async => _err(500, 'provider_error'));

      try {
        await scanWith(client);
        fail('expected a ScanServer');
      } on ScanServer catch (error) {
        expect('$error', isNot(contains('secret-token-abc')));
      }
    });
  });
}
