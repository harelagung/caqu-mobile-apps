import 'dart:typed_data';

import 'scanned_receipt.dart';

abstract interface class ReceiptScanRepository {
  Future<ScannedReceipt> scan({
    required Uint8List bytes,
    required String mimeType,
    required List<String> categories,
  });
}
