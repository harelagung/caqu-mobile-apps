import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'package:caqu/features/transaction/domain/transaction_item.dart';

import '../domain/receipt_scan_repository.dart';
import '../domain/scan_failure.dart';
import '../domain/scan_settings_repository.dart';
import '../domain/scanned_receipt.dart';
import 'api_config.dart';

class ReceiptScanRepositoryHttp implements ReceiptScanRepository {
  ReceiptScanRepositoryHttp(
    this._client,
    this._settings, {
    String? baseUrl,
    Duration? timeout,
  }) : _baseUrl = baseUrl ?? apiBaseUrl,
       _timeout = timeout ?? const Duration(seconds: 45);

  final http.Client _client;
  final ScanSettingsRepository _settings;
  final String _baseUrl;
  final Duration _timeout;

  @override
  Future<ScannedReceipt> scan({
    required Uint8List bytes,
    required String mimeType,
    required List<String> categories,
  }) async {
    final stored = await _settings.getToken();
    final token = stored ?? await _registerDevice();
    try {
      return await _postScan(
        bytes: bytes,
        mimeType: mimeType,
        categories: categories,
        token: token,
      );
    } on ScanUnauthorized {
      await _settings.clearToken();
      final next = await _registerDevice();
      return _postScan(
        bytes: bytes,
        mimeType: mimeType,
        categories: categories,
        token: next,
      );
    }
  }

  Future<String> _registerDevice() async {
    final response = await _post(Uri.parse('$_baseUrl/api/v1/devices'));
    if (response.statusCode == 429) {
      throw const ScanRateLimited();
    }
    if (response.statusCode != 201) {
      if (response.statusCode >= 500) {
        throw const ScanServer();
      }
      throw const ScanInvalid();
    }
    final token = _body(response.body)?['token'];
    if (token is String && token.isNotEmpty) {
      await _settings.setToken(token);
      return token;
    }
    throw const ScanInvalid();
  }

  Future<http.Response> _post(Uri uri) async {
    try {
      return await _client
          .post(uri, headers: const {'Accept': 'application/json'})
          .timeout(_timeout);
    } on TimeoutException {
      throw const ScanTimeout();
    } on SocketException {
      throw const ScanOffline();
    } on http.ClientException {
      throw const ScanOffline();
    }
  }

  Future<ScannedReceipt> _postScan({
    required Uint8List bytes,
    required String mimeType,
    required List<String> categories,
    required String token,
  }) async {
    if (mimeType != 'image/jpeg' && mimeType != 'image/png' && mimeType != 'image/webp') {
      throw const ScanUnsupportedFormat();
    }
    late final MediaType contentType;
    try {
      contentType = MediaType.parse(mimeType);
    } on FormatException {
      throw const ScanUnsupportedFormat();
    }
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/api/v1/receipts/scan'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';
    for (var i = 0; i < categories.length; i++) {
      request.fields['categories[$i]'] = categories[i];
    }
    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: 'receipt.${_extensionFor(mimeType)}',
        contentType: contentType,
      ),
    );
    late final http.Response response;
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ScanTimeout();
    } on SocketException {
      throw const ScanOffline();
    } on http.ClientException {
      throw const ScanOffline();
    }
    switch (response.statusCode) {
      case 200:
        return _parseReceipt(response.body, categories);
      case 401:
        throw const ScanUnauthorized();
      case 413:
        throw const ScanImageTooLarge();
      case 422:
        throw _mapUnprocessable(response.body);
      case 429:
        throw const ScanRateLimited();
      case 502:
        throw const ScanServer();
      case 504:
        throw const ScanTimeout();
      default:
        if (response.statusCode >= 500) {
          throw const ScanServer();
        }
        throw const ScanInvalid();
    }
  }

  ScanFailure _mapUnprocessable(String body) {
    final error = _body(body)?['error'];
    final code = error is Map ? error['code'] : null;
    if (code == 'not_a_receipt') {
      return const ScanNotAReceipt();
    }
    return const ScanInvalid();
  }

  ScannedReceipt _parseReceipt(String body, List<String> categories) {
    final map = _body(body);
    if (map == null) {
      throw const ScanInvalid();
    }
    return ScannedReceipt(
      merchant: _parseMerchant(map['merchant']),
      date: _parseDate(map['date']),
      total: _parsePositive(map['total']),
      categorySuggestion: _parseSuggestion(map['category_suggestion'], categories),
      items: _parseItems(map['items']),
      subtotal: _parsePositive(map['subtotal']),
      tax: _parsePositive(map['tax']),
      discount: _parsePositive(map['discount']),
    );
  }

  List<TransactionItem> _parseItems(Object? value) {
    if (value is! List) {
      return const [];
    }
    final items = <TransactionItem>[];
    for (final row in value) {
      if (row is! Map) {
        continue;
      }
      final item = TransactionItem.tryParse(row['name'], row['qty'], row['price']);
      if (item != null) {
        items.add(item);
      }
    }
    return items;
  }

  Map<String, Object?>? _body(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, Object?>) {
        return decoded;
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  String? _parseMerchant(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.length > 100) {
      return trimmed.substring(0, 100);
    }
    return trimmed;
  }

  int? _parsePositive(Object? value) {
    if (value is int && value > 0) {
      return value;
    }
    return null;
  }

  DateTime? _parseDate(Object? value) {
    if (value is! String) {
      return null;
    }
    final parts = value.split('-');
    if (parts.length != 3) {
      return null;
    }
    if (parts[0].length != 4 || parts[1].length != 2 || parts[2].length != 2) {
      return null;
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) {
      return null;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    final now = DateTime.now();
    if (date.isAfter(DateTime(now.year, now.month, now.day))) {
      return null;
    }
    return date;
  }

  String? _parseSuggestion(Object? value, List<String> categories) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return null;
    }
    for (final name in categories) {
      if (name.trim().toLowerCase() == trimmed) {
        return name;
      }
    }
    return null;
  }

  String _extensionFor(String mimeType) {
    switch (mimeType) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      default:
        return 'jpg';
    }
  }
}
