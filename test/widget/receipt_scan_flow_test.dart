import 'dart:typed_data';

import 'package:caqu/app.dart';
import 'package:caqu/core/db/app_database.dart';
import 'package:caqu/core/db/database_providers.dart';
import 'package:caqu/core/utils/currency_format.dart';
import 'package:caqu/core/utils/date_format.dart';
import 'package:caqu/features/receipt/domain/receipt_scan_repository.dart';
import 'package:caqu/features/receipt/domain/scan_failure.dart';
import 'package:caqu/features/receipt/domain/scanned_receipt.dart';
import 'package:caqu/features/receipt/presentation/receipt_providers.dart';
import 'package:caqu/features/transaction/data/transaction_repository_sqflite.dart';
import 'package:caqu/features/transaction/domain/transaction.dart';
import 'package:caqu/features/transaction/domain/transaction_filter.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/in_memory_db.dart';
import '../support/test_app.dart';

Uint8List get jpegBytes =>
    Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46]);

Uint8List get heicBytes => Uint8List.fromList([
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

class FakeReceiptScanRepository implements ReceiptScanRepository {
  FakeReceiptScanRepository({this.receipt, this.failure});

  final ScannedReceipt? receipt;
  final ScanFailure? failure;
  int calls = 0;
  Uint8List? seenBytes;
  String? seenMimeType;

  @override
  Future<ScannedReceipt> scan({
    required Uint8List bytes,
    required String mimeType,
    required List<String> categories,
  }) async {
    calls++;
    seenBytes = bytes;
    seenMimeType = mimeType;
    final error = failure;
    if (error != null) {
      throw error;
    }
    return receipt ?? const ScannedReceipt();
  }
}

class FakeImagePicker extends ImagePicker {
  FakeImagePicker({this.bytes, this.mimeType = 'image/jpeg'});

  Uint8List? bytes;
  final String mimeType;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    final data = bytes;
    if (data == null) {
      return null;
    }
    return XFile.fromData(data, mimeType: mimeType, name: 'receipt.jpg');
  }
}

Future<AppDatabase> pumpScanApp(
  WidgetTester tester, {
  required FakeReceiptScanRepository fakeRepo,
  required FakeImagePicker fakePicker,
  bool? available,
}) async {
  tester.view.physicalSize = const Size(1080, 2160);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  final appDatabase = await tester.runAsync(
    () => openTestDatabaseWithoutSamples(factory: databaseFactoryFfiNoIsolate),
  );
  if (appDatabase == null) {
    throw StateError('runAsync returned before the in-memory database was open');
  }
  addTearDown(appDatabase.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(appDatabase),
        receiptScanRepositoryProvider.overrideWithValue(fakeRepo),
        scanImagePickerProvider.overrideWithValue(fakePicker),
        if (available != null) scanAvailableProvider.overrideWithValue(available),
      ],
      child: const CaquApp(),
    ),
  );
  await tester.pumpAndSettle();
  return appDatabase;
}

Future<void> openExpenseForm(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(CategoryTile, 'Pengeluaran'));
  await tester.pumpAndSettle();
  expect(find.text('Tambah Transaksi'), findsOneWidget);
}

Future<void> tapScanAction(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Scan Struk'));
  await tester.tap(find.text('Scan Struk'));
  await tester.pumpAndSettle();
}

Future<void> acceptConsentAndPickGallery(WidgetTester tester) async {
  await tapScanAction(tester);
  expect(find.text('Kirim foto struk?'), findsOneWidget);
  await tester.tap(find.text('Lanjutkan'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Pilih dari Galeri'));
}

Future<void> settleScanResult(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Future<void> dismissMessage(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
}

void main() {
  setUp(setUpWidgetTest);

  group('scan action availability', () {
    testWidgets('disabled with no API URL and the form still works', (tester) async {
      await pumpScanApp(
        tester,
        fakeRepo: FakeReceiptScanRepository(),
        fakePicker: FakeImagePicker(bytes: jpegBytes),
      );
      await openExpenseForm(tester);

      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Scan Struk'),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Butuh koneksi internet'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(1), 'Kopi');
      expect(find.text('Kopi'), findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('disabled offline', (tester) async {
      await pumpScanApp(
        tester,
        fakeRepo: FakeReceiptScanRepository(),
        fakePicker: FakeImagePicker(bytes: jpegBytes),
        available: false,
      );
      await openExpenseForm(tester);

      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Scan Struk'),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Butuh koneksi internet'), findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 90)));
  });

  group('successful scan', () {
    testWidgets('prefills the form and never the wallet', (tester) async {
      final scanDay = dayStart(DateTime.now().subtract(const Duration(days: 2)));
      final fakeRepo = FakeReceiptScanRepository(
        receipt: ScannedReceipt(
          merchant: 'Indomaret',
          date: scanDay,
          total: 47500,
          categorySuggestion: 'Makanan',
        ),
      );
      await pumpScanApp(
        tester,
        fakeRepo: fakeRepo,
        fakePicker: FakeImagePicker(bytes: jpegBytes),
        available: true,
      );
      await openExpenseForm(tester);

      await acceptConsentAndPickGallery(tester);
      await settleScanResult(tester);

      expect(fakeRepo.calls, 1);
      expect(find.text('Indomaret'), findsOneWidget);
      expect(find.text(formatRupiahDigits(47500)), findsOneWidget);
      expect(find.text('Makanan'), findsOneWidget);
      expect(find.text(formatTanggalPendek(scanDay)), findsOneWidget);
      expect(find.text('Pilih dompet'), findsOneWidget);
      expect(find.text('Periksa hasil scan sebelum menyimpan.'), findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('keeps existing input and still sets the date', (tester) async {
      final scanDay = dayStart(DateTime.now().subtract(const Duration(days: 2)));
      final fakeRepo = FakeReceiptScanRepository(
        receipt: ScannedReceipt(
          merchant: 'Indomaret',
          date: scanDay,
          total: 99999,
          categorySuggestion: 'Makanan',
        ),
      );
      await pumpScanApp(
        tester,
        fakeRepo: fakeRepo,
        fakePicker: FakeImagePicker(bytes: jpegBytes),
        available: true,
      );
      await openExpenseForm(tester);

      await tester.enterText(find.byType(TextFormField).at(0), '20000');
      await tester.enterText(find.byType(TextFormField).at(1), 'Warung kopi');
      await tester.tap(find.text('Pilih kategori'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transport').last);
      await tester.pumpAndSettle();

      await acceptConsentAndPickGallery(tester);
      await settleScanResult(tester);

      expect(find.text('Warung kopi'), findsOneWidget);
      expect(find.text(formatRupiahDigits(20000)), findsOneWidget);
      expect(find.text('Transport'), findsOneWidget);
      expect(find.text(formatTanggalPendek(scanDay)), findsOneWidget);
      expect(find.text('Indomaret'), findsNothing);
    }, timeout: const Timeout(Duration(seconds: 90)));
  });

  group('failures', () {
    Future<void> driveGalleryFailure(WidgetTester tester, ScanFailure failure) async {
      final fakeRepo = FakeReceiptScanRepository(failure: failure);
      await pumpScanApp(
        tester,
        fakeRepo: fakeRepo,
        fakePicker: FakeImagePicker(bytes: jpegBytes),
        available: true,
      );
      await openExpenseForm(tester);
      await acceptConsentAndPickGallery(tester);
      await settleScanResult(tester);
    }

    Future<void> expectUsableForm(WidgetTester tester, String message) async {
      expect(find.text(message), findsOneWidget);
      expect(find.text('Tambah Transaksi'), findsOneWidget);
      expect(find.text('Scan Struk'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Simpan'))
            .onPressed,
        isNotNull,
      );
    }

    testWidgets('offline shows its message', (tester) async {
      await driveGalleryFailure(tester, const ScanOffline());
      await expectUsableForm(tester, 'Butuh koneksi internet untuk scan struk.');
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('timeout shows its message', (tester) async {
      await driveGalleryFailure(tester, const ScanTimeout());
      await expectUsableForm(
        tester,
        'Pemrosesan terlalu lama. Coba lagi atau isi manual.',
      );
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('not a receipt shows its message', (tester) async {
      await driveGalleryFailure(tester, const ScanNotAReceipt());
      await expectUsableForm(
        tester,
        'Foto tidak terbaca sebagai struk. Coba foto yang lebih jelas.',
      );
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('rate limited shows its message', (tester) async {
      await driveGalleryFailure(tester, const ScanRateLimited());
      await expectUsableForm(
        tester,
        'Batas scan tercapai. Coba lagi nanti atau isi manual.',
      );
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('too large shows its message', (tester) async {
      await driveGalleryFailure(tester, const ScanImageTooLarge());
      await expectUsableForm(tester, 'Foto terlalu besar. Pilih foto lain.');
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('unsupported format shows its message', (tester) async {
      await driveGalleryFailure(tester, const ScanUnsupportedFormat());
      await expectUsableForm(
        tester,
        'Format foto tidak didukung. Pilih foto JPEG, PNG, atau WebP.',
      );
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('server error shows the generic message', (tester) async {
      await driveGalleryFailure(tester, const ScanServer());
      await expectUsableForm(tester, 'Gagal memproses struk. Isi manual atau coba lagi.');
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('invalid shows the generic message', (tester) async {
      await driveGalleryFailure(tester, const ScanInvalid());
      await expectUsableForm(tester, 'Gagal memproses struk. Isi manual atau coba lagi.');
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('unauthorized shows the generic message', (tester) async {
      await driveGalleryFailure(tester, const ScanUnauthorized());
      await expectUsableForm(tester, 'Gagal memproses struk. Isi manual atau coba lagi.');
    }, timeout: const Timeout(Duration(seconds: 90)));
  });

  group('consent', () {
    testWidgets('decline makes no call', (tester) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(total: 1000),
      );
      await pumpScanApp(
        tester,
        fakeRepo: fakeRepo,
        fakePicker: FakeImagePicker(bytes: jpegBytes),
        available: true,
      );
      await openExpenseForm(tester);

      await tapScanAction(tester);
      expect(find.text('Kirim foto struk?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Kirim foto struk?'), findsNothing);
      expect(fakeRepo.calls, 0);
      expect(find.text('Periksa hasil scan sebelum menyimpan.'), findsNothing);
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('accept proceeds and the next scan skips the dialog', (tester) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(total: 1000),
      );
      await pumpScanApp(
        tester,
        fakeRepo: fakeRepo,
        fakePicker: FakeImagePicker(bytes: jpegBytes),
        available: true,
      );
      await openExpenseForm(tester);

      await tapScanAction(tester);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih dari Galeri'), findsOneWidget);
      await tester.tap(find.text('Pilih dari Galeri'));
      await settleScanResult(tester);
      expect(fakeRepo.calls, 1);
      await dismissMessage(tester);

      await tapScanAction(tester);
      expect(find.text('Kirim foto struk?'), findsNothing);
      expect(find.text('Pilih dari Galeri'), findsOneWidget);
      await tester.tap(find.text('Pilih dari Galeri'));
      await settleScanResult(tester);
      expect(fakeRepo.calls, 2);
    }, timeout: const Timeout(Duration(seconds: 90)));
  });

  group('image sources', () {
    testWidgets('camera and gallery reach the repository', (tester) async {
      final cameraBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x01]);
      final galleryBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]);
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(total: 1000),
      );
      final fakePicker = FakeImagePicker(bytes: cameraBytes);
      await pumpScanApp(
        tester,
        fakeRepo: fakeRepo,
        fakePicker: fakePicker,
        available: true,
      );
      await openExpenseForm(tester);

      await tapScanAction(tester);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ambil Foto'));
      await settleScanResult(tester);
      expect(fakeRepo.calls, 1);
      expect(fakeRepo.seenBytes, orderedEquals(cameraBytes));
      expect(fakeRepo.seenMimeType, 'image/jpeg');
      await dismissMessage(tester);

      fakePicker.bytes = galleryBytes;
      await tapScanAction(tester);
      expect(find.text('Kirim foto struk?'), findsNothing);
      await tester.tap(find.text('Pilih dari Galeri'));
      await settleScanResult(tester);
      expect(fakeRepo.calls, 2);
      expect(fakeRepo.seenBytes, orderedEquals(galleryBytes));
      expect(fakeRepo.seenMimeType, 'image/png');
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('a cancelled picker makes no call', (tester) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(total: 1000),
      );
      await pumpScanApp(
        tester,
        fakeRepo: fakeRepo,
        fakePicker: FakeImagePicker(),
        available: true,
      );
      await openExpenseForm(tester);

      await tapScanAction(tester);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari Galeri'));
      await settleScanResult(tester);

      expect(fakeRepo.calls, 0);
      expect(
        find.text('Format foto tidak didukung. Pilih foto JPEG, PNG, atau WebP.'),
        findsNothing,
      );
      expect(find.text('Scan Struk'), findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('a HEIC-like file stops before upload', (tester) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(total: 1000),
      );
      await pumpScanApp(
        tester,
        fakeRepo: fakeRepo,
        fakePicker: FakeImagePicker(bytes: heicBytes, mimeType: 'image/heic'),
        available: true,
      );
      await openExpenseForm(tester);

      await tapScanAction(tester);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih dari Galeri'));
      await settleScanResult(tester);

      expect(fakeRepo.calls, 0);
      expect(
        find.text('Format foto tidak didukung. Pilih foto JPEG, PNG, atau WebP.'),
        findsOneWidget,
      );
    }, timeout: const Timeout(Duration(seconds: 90)));
  });

  group('saving after a scan', () {
    testWidgets('writes a normal transaction row', (tester) async {
      final scanDay = dayStart(DateTime.now().subtract(const Duration(days: 2)));
      final fakeRepo = FakeReceiptScanRepository(
        receipt: ScannedReceipt(
          merchant: 'Indomaret',
          date: scanDay,
          total: 47500,
          categorySuggestion: 'Makanan',
        ),
      );
      final appDatabase = await pumpScanApp(
        tester,
        fakeRepo: fakeRepo,
        fakePicker: FakeImagePicker(bytes: jpegBytes),
        available: true,
      );
      final transactions = TransactionRepositorySqflite(appDatabase);
      await openExpenseForm(tester);

      await acceptConsentAndPickGallery(tester);
      await settleScanResult(tester);
      expect(find.text('Periksa hasil scan sebelum menyimpan.'), findsOneWidget);
      await dismissMessage(tester);

      final container = ProviderScope.containerOf(
        tester.element(find.text('Tambah Transaksi')),
      );
      await (await appDatabase.database).insert('dompet', {
        'nama': 'Dana darurat',
        'saldo': 0,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      container.invalidate(walletListProvider);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pilih dompet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dana darurat'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await pumpUntil(tester, () => find.text('Tambah Transaksi').evaluate().isEmpty);
      await tester.pumpAndSettle();

      final saved = await transactions.list(const TransactionFilter());
      expect(saved, hasLength(1));
      expect(saved.single.tipe, TransactionType.expense);
      expect(saved.single.judul, 'Indomaret');
      expect(saved.single.nominal, 47500);
      expect(saved.single.kategoriNama, 'Makanan');
      expect(saved.single.tanggal, scanDay.millisecondsSinceEpoch);
      expect(saved.single.dompetNama, 'Dana darurat');
    }, timeout: const Timeout(Duration(seconds: 90)));
  });
}
