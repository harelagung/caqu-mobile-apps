import 'dart:typed_data';

import 'package:caqu/features/auth/presentation/auth_providers.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:caqu/features/receipt/data/api_config.dart';
import 'package:caqu/features/receipt/data/receipt_scan_repository_http.dart';
import 'package:caqu/features/receipt/data/scan_settings_repository_shared_prefs.dart';
import 'package:caqu/features/receipt/domain/receipt_scan_repository.dart';
import 'package:caqu/features/receipt/domain/scan_settings_repository.dart';
import 'package:caqu/features/receipt/domain/scanned_receipt.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

final scanSettingsRepositoryProvider = Provider<ScanSettingsRepository>(
  (ref) => ScanSettingsRepositorySharedPrefs(ref.watch(sharedPreferencesProvider)),
);

final receiptScanRepositoryProvider = Provider<ReceiptScanRepository>(
  (ref) =>
      ReceiptScanRepositoryHttp(http.Client(), ref.watch(scanSettingsRepositoryProvider)),
);

final connectivityProvider = Provider<Connectivity>((ref) => Connectivity());

final scanImagePickerProvider = Provider<ImagePicker>((ref) => ImagePicker());

final connectivityStatusProvider = StreamProvider<List<ConnectivityResult>>((ref) async* {
  final connectivity = ref.watch(connectivityProvider);
  yield await connectivity.checkConnectivity();
  yield* connectivity.onConnectivityChanged;
});

final scanAvailableProvider = Provider<bool>((ref) {
  if (apiBaseUrl.isEmpty) {
    return false;
  }
  final status = ref.watch(connectivityStatusProvider).value;
  if (status == null || status.isEmpty) {
    return false;
  }
  return !status.contains(ConnectivityResult.none);
});

final scanControllerProvider = AsyncNotifierProvider<ScanController, ScannedReceipt?>(
  ScanController.new,
  retry: (count, error) => null,
);

class ScanController extends AsyncNotifier<ScannedReceipt?> {
  @override
  Future<ScannedReceipt?> build() async => null;

  Future<AsyncValue<ScannedReceipt>> scan({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    state = const AsyncLoading();
    final repository = ref.read(receiptScanRepositoryProvider);
    final categories =
        ref.read(categoryListProvider).value?.map((category) => category.nama).toList() ??
        const <String>[];
    final result = await AsyncValue.guard(
      () => repository.scan(bytes: bytes, mimeType: mimeType, categories: categories),
    );
    if (!ref.mounted) {
      return result;
    }
    state = result;
    return result;
  }
}
