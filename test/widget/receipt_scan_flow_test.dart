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
import 'package:caqu/features/transaction/domain/transaction_item.dart';
import 'package:caqu/features/transaction/presentation/transaction_items_page.dart';
import 'package:caqu/features/wallet/presentation/wallet_providers.dart';
import 'package:caqu/widgets/category_tile.dart';
import 'package:caqu/widgets/transaction_list_item.dart';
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

class SequencedReceiptScanRepository implements ReceiptScanRepository {
  SequencedReceiptScanRepository(this._results);

  final List<Object> _results;
  int calls = 0;

  @override
  Future<ScannedReceipt> scan({
    required Uint8List bytes,
    required String mimeType,
    required List<String> categories,
  }) async {
    final result = _results[calls];
    calls++;
    if (result is ScanFailure) {
      throw result;
    }
    return result as ScannedReceipt;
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
  required ReceiptScanRepository fakeRepo,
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

/// Plants a wallet holding [nominal] of income so the expense about to be saved is selectable.
/// The picker disables a wallet the expense would drive negative, and a freshly created wallet
/// reads zero until a transaction moves money into it.
Future<void> fundWallet(
  WidgetTester tester,
  AppDatabase appDatabase, {
  required String name,
  required int nominal,
}) async {
  final container = ProviderScope.containerOf(
    tester.element(find.text('Tambah Transaksi')),
  );
  final db = await appDatabase.database;
  final walletId = await db.insert('dompet', {
    'nama': name,
    'saldo': 0,
    'created_at': DateTime.now().millisecondsSinceEpoch,
  });
  await db.insert('transaksi', {
    'judul': 'Saldo awal',
    'nominal': nominal,
    'tipe': 'income',
    'kategori_id': null,
    'dompet_id': walletId,
    'tanggal': DateTime.now().millisecondsSinceEpoch,
    'catatan': null,
    'created_at': DateTime.now().millisecondsSinceEpoch,
  });
  container.invalidate(walletListProvider);
  await tester.pumpAndSettle();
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

Future<void> openItemsPage(WidgetTester tester, String triggerText) async {
  ScaffoldMessenger.of(tester.element(find.text('Tambah Transaksi')))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
  final trigger = find.text(triggerText);
  final states = tester.stateList<ScrollableState>(find.byType(Scrollable));
  final formList = states.firstWhere(
    (state) =>
        state.position.viewportDimension > 200 && state.position.maxScrollExtent > 0,
  );
  formList.position.jumpTo(formList.position.maxScrollExtent);
  await tester.pumpAndSettle();
  await tester.tap(trigger);
  await tester.pumpAndSettle();
  expect(find.byType(TransactionItemsPage), findsOneWidget);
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

    testWidgets('shows a scanned tax as a fee row without a quantity', (tester) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(
          merchant: 'Kopi Nako',
          total: 13200,
          categorySuggestion: 'Makanan',
          subtotal: 12000,
          tax: 1200,
          items: [
            TransactionItem(nama: 'Indomie', qty: 2, harga: 3500),
            TransactionItem(nama: 'Teh', qty: 1, harga: 5000),
          ],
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
      await dismissMessage(tester);

      expect(find.text(formatRupiahDigits(13200)), findsOneWidget);
      await openItemsPage(tester, '3 baris • Rp 13.200');

      expect(find.text('Jumlah rincian Rp 13.200'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Pajak'), findsOneWidget);
      expect(find.text('Jumlah'), findsNWidgets(2));
      expect(find.text('Total Rp 1.200'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(TransactionItemsPage),
          matching: find.text('Simpan'),
        ),
      );
      await tester.pumpAndSettle();

      final amountField = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller?.text == '13.200',
      );
      expect(amountField, findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 120)));

    testWidgets('adds no fee row when the items already include the tax', (tester) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(
          merchant: 'Holland Bakery',
          total: 56000,
          categorySuggestion: 'Makanan',
          subtotal: 50450,
          tax: 5550,
          items: [
            TransactionItem(nama: 'Bika Ambon Ptg', qty: 2, harga: 7700),
            TransactionItem(nama: 'Bika Ambon Cup', qty: 2, harga: 10400),
            TransactionItem(nama: 'Kue Ku Ketan', qty: 3, harga: 6600),
          ],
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
      await dismissMessage(tester);

      expect(find.text(formatRupiahDigits(56000)), findsOneWidget);
      await openItemsPage(tester, '3 baris • Rp 56.000');

      expect(find.text('Jumlah rincian Rp 56.000'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Pajak'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(TransactionItemsPage),
          matching: find.text('Simpan'),
        ),
      );
      await tester.pumpAndSettle();

      final amountField = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller?.text == '56.000',
      );
      expect(amountField, findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 120)));

    testWidgets('adds a new row and folds it into the total', (tester) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(
          merchant: 'Indomaret',
          total: 12000,
          categorySuggestion: 'Makanan',
          items: [
            TransactionItem(nama: 'Indomie', qty: 2, harga: 3500),
            TransactionItem(nama: 'Teh', qty: 1, harga: 5000),
          ],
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
      await dismissMessage(tester);

      await openItemsPage(tester, '2 baris • Rp 12.000');

      await tester.ensureVisible(find.text('Tambah Lainnya'));
      await tester.tap(find.text('Tambah Lainnya'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      final count = fields.evaluate().length;
      await tester.enterText(fields.at(count - 3), 'Biaya');
      await tester.enterText(fields.at(count - 2), '1');
      await tester.enterText(fields.at(count - 1), '3.000');
      await tester.pumpAndSettle();

      expect(find.text('Jumlah rincian Rp 15.000'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(TransactionItemsPage),
          matching: find.text('Simpan'),
        ),
      );
      await tester.pumpAndSettle();

      final amountField = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller?.text == '15.000',
      );
      expect(amountField, findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 120)));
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

    testWidgets('a failed scan after a success shows the failure, not the old receipt', (
      tester,
    ) async {
      final repo = SequencedReceiptScanRepository([
        const ScannedReceipt(
          merchant: 'Indomaret',
          total: 47500,
          categorySuggestion: 'Makanan',
        ),
        const ScanNotAReceipt(),
      ]);
      await pumpScanApp(
        tester,
        fakeRepo: repo,
        fakePicker: FakeImagePicker(bytes: jpegBytes),
        available: true,
      );
      await openExpenseForm(tester);

      await acceptConsentAndPickGallery(tester);
      await settleScanResult(tester);
      expect(find.text('Indomaret'), findsOneWidget);
      await dismissMessage(tester);

      await tapScanAction(tester);
      await tester.tap(find.text('Pilih dari Galeri'));
      await settleScanResult(tester);

      expect(
        find.text('Foto tidak terbaca sebagai struk. Coba foto yang lebih jelas.'),
        findsOneWidget,
      );
      expect(find.text('Periksa hasil scan sebelum menyimpan.'), findsNothing);
    }, timeout: const Timeout(Duration(seconds: 90)));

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

      await fundWallet(tester, appDatabase, name: 'Dana darurat', nominal: 100000);

      await tester.tap(find.text('Pilih dompet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dana darurat'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await pumpUntil(tester, () => find.text('Tambah Transaksi').evaluate().isEmpty);
      await tester.pumpAndSettle();

      // The funding income and the scanned expense.
      final saved = await transactions.list(const TransactionFilter());
      expect(saved, hasLength(2));
      final expense = saved.firstWhere((t) => t.tipe == TransactionType.expense);
      expect(expense.judul, 'Indomaret');
      expect(expense.nominal, 47500);
      expect(expense.kategoriNama, 'Makanan');
      expect(expense.tanggal, scanDay.millisecondsSinceEpoch);
      expect(expense.dompetNama, 'Dana darurat');
    }, timeout: const Timeout(Duration(seconds: 90)));

    testWidgets('scan items are edited, saved, and shown on the detail screen', (
      tester,
    ) async {
      final scanDay = dayStart(DateTime.now().subtract(const Duration(days: 2)));
      final fakeRepo = FakeReceiptScanRepository(
        receipt: ScannedReceipt(
          merchant: 'Indomaret',
          date: scanDay,
          total: 47500,
          categorySuggestion: 'Makanan',
          items: const [
            TransactionItem(nama: 'Indomie', qty: 2, harga: 3500),
            TransactionItem(nama: 'Teh', qty: 1, harga: 5000),
          ],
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
      await dismissMessage(tester);

      expect(find.text('Rincian Struk'), findsOneWidget);
      expect(find.text('2 baris • Rp 12.000'), findsOneWidget);
      await openItemsPage(tester, '2 baris • Rp 12.000');

      expect(find.text('Total Rp 7.000'), findsOneWidget);
      expect(find.text('Total Rp 5.000'), findsOneWidget);

      final nameField = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller?.text == 'Indomie',
      );
      await tester.enterText(nameField, 'Indomie Goreng');
      await tester.pumpAndSettle();
      expect(find.text('Jumlah rincian Rp 12.000'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(TransactionItemsPage),
          matching: find.text('Simpan'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tambah Transaksi'), findsOneWidget);

      await fundWallet(tester, appDatabase, name: 'Dana darurat', nominal: 100000);

      await tester.tap(find.text('Pilih dompet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dana darurat'));
      await tester.pumpAndSettle();

      // The trigger row adds one row to the form, so the save button sits just
      // below the fold and needs the same scroll the trigger needed.
      final saveScrollers = tester.stateList<ScrollableState>(find.byType(Scrollable));
      final saveList = saveScrollers.firstWhere(
        (state) =>
            state.position.viewportDimension > 200 && state.position.maxScrollExtent > 0,
      );
      saveList.position.jumpTo(saveList.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await pumpUntil(tester, () => find.text('Tambah Transaksi').evaluate().isEmpty);
      await tester.pumpAndSettle();

      final saved = await transactions.list(const TransactionFilter());
      final expense = saved.firstWhere((t) => t.tipe == TransactionType.expense);
      final stored = await transactions.itemsFor(expense.id);
      expect(stored.map((item) => item.nama), ['Indomie Goreng', 'Teh']);

      await tester.tap(find.bySemanticsLabel('Riwayat'));
      await tester.pumpAndSettle();
      // The funding income is a second row, so the scanned expense is picked by its title.
      await tester.tap(find.widgetWithText(TransactionListItem, 'Indomaret'));
      await tester.pumpAndSettle();

      expect(find.text('Rincian (2)'), findsOneWidget);
      final detailTrigger = find.text('Rincian (2)');
      final detailScrollers = tester.stateList<ScrollableState>(find.byType(Scrollable));
      final scrollableDetail = detailScrollers.where(
        (state) =>
            state.position.viewportDimension > 200 && state.position.maxScrollExtent > 0,
      );
      if (scrollableDetail.isNotEmpty) {
        scrollableDetail.first.position.jumpTo(
          scrollableDetail.first.position.maxScrollExtent,
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(detailTrigger);
      await tester.pumpAndSettle();

      expect(find.text('Indomie Goreng'), findsOneWidget);
      expect(find.text('Jumlah rincian Rp 12.000'), findsOneWidget);
      expect(find.text('\u2212Rp 47.500'), findsNothing);
    }, timeout: const Timeout(Duration(seconds: 120)));

    testWidgets('deleting a row then saving writes the reduced total', (tester) async {
      final scanDay = dayStart(DateTime.now().subtract(const Duration(days: 2)));
      final fakeRepo = FakeReceiptScanRepository(
        receipt: ScannedReceipt(
          merchant: 'Indomaret',
          date: scanDay,
          total: 47500,
          categorySuggestion: 'Makanan',
          items: const [
            TransactionItem(nama: 'Indomie', qty: 2, harga: 3500),
            TransactionItem(nama: 'Teh', qty: 1, harga: 5000),
          ],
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
      await dismissMessage(tester);
      await openItemsPage(tester, '2 baris • Rp 12.000');

      await tester.tap(find.byTooltip('Hapus baris').last);
      await tester.pumpAndSettle();
      expect(find.text('Jumlah rincian Rp 7.000'), findsOneWidget);
      expect(find.text('Total Rp 7.000'), findsOneWidget);
      expect(find.text('Total Rp 5.000'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(TransactionItemsPage),
          matching: find.text('Simpan'),
        ),
      );
      await tester.pumpAndSettle();

      final amountField = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller?.text == '7.000',
      );
      expect(amountField, findsOneWidget);

      await fundWallet(tester, appDatabase, name: 'Dana darurat', nominal: 100000);

      await tester.tap(find.text('Pilih dompet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dana darurat'));
      await tester.pumpAndSettle();

      final saveScrollers = tester.stateList<ScrollableState>(find.byType(Scrollable));
      final saveList = saveScrollers.firstWhere(
        (state) =>
            state.position.viewportDimension > 200 && state.position.maxScrollExtent > 0,
      );
      saveList.position.jumpTo(saveList.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await pumpUntil(tester, () => find.text('Tambah Transaksi').evaluate().isEmpty);
      await tester.pumpAndSettle();

      final saved = await transactions.list(const TransactionFilter());
      final expense = saved.firstWhere((t) => t.tipe == TransactionType.expense);
      expect(expense.nominal, 7000);
      expect((await transactions.itemsFor(expense.id)).map((item) => item.nama), [
        'Indomie',
      ]);
    }, timeout: const Timeout(Duration(seconds: 120)));

    testWidgets('saving an emptied list keeps the scanned nominal', (tester) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(
          merchant: 'Indomaret',
          total: 12000,
          categorySuggestion: 'Makanan',
          items: [TransactionItem(nama: 'Indomie', qty: 2, harga: 3500)],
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
      await dismissMessage(tester);
      await openItemsPage(tester, '1 baris • Rp 7.000');

      await tester.tap(find.byTooltip('Hapus baris'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(TransactionItemsPage),
          matching: find.text('Simpan'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tambah Transaksi'), findsOneWidget);
      expect(find.text('Rincian Struk'), findsNothing);
      final amountField = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller?.text == '12.000',
      );
      expect(amountField, findsOneWidget);

      await fundWallet(tester, appDatabase, name: 'Dana darurat', nominal: 100000);

      await tester.tap(find.text('Pilih dompet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dana darurat'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan'));
      await pumpUntil(tester, () => find.text('Tambah Transaksi').evaluate().isEmpty);
      await tester.pumpAndSettle();

      final saved = await transactions.list(const TransactionFilter());
      final expense = saved.firstWhere((t) => t.tipe == TransactionType.expense);
      expect(expense.nominal, 12000);
      expect(await transactions.itemsFor(expense.id), isEmpty);
    }, timeout: const Timeout(Duration(seconds: 120)));

    testWidgets('closing dirty: Tetap disini stays, Batal discards and returns', (
      tester,
    ) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(
          total: 12000,
          items: [TransactionItem(nama: 'Indomie', qty: 2, harga: 3500)],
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
      await dismissMessage(tester);
      await openItemsPage(tester, '1 baris • Rp 7.000');

      final nameField = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller?.text == 'Indomie',
      );
      await tester.enterText(nameField, 'Indomie Goreng');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Perubahan belum disimpan?'), findsOneWidget);

      await tester.tap(find.text('Tetap disini'));
      await tester.pumpAndSettle();
      expect(find.byType(TransactionItemsPage), findsOneWidget);
      expect(find.text('Perubahan belum disimpan?'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Perubahan belum disimpan?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Transaksi'), findsOneWidget);
      expect(find.text('1 baris • Rp 7.000'), findsOneWidget);

      await openItemsPage(tester, '1 baris • Rp 7.000');
      final reopened = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller?.text == 'Indomie',
      );
      expect(reopened, findsOneWidget);
      expect(find.text('Total Rp 7.000'), findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 120)));

    testWidgets('saving with an invalid row is blocked on the page', (tester) async {
      final fakeRepo = FakeReceiptScanRepository(
        receipt: const ScannedReceipt(
          total: 12000,
          items: [TransactionItem(nama: 'Indomie', qty: 2, harga: 3500)],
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
      await dismissMessage(tester);
      await openItemsPage(tester, '1 baris • Rp 7.000');

      final priceField = find.byWidgetPredicate(
        (widget) => widget is TextFormField && widget.controller?.text == '3.500',
      );
      await tester.enterText(priceField, '');
      await tester.pumpAndSettle();
      expect(find.text('Total —'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(TransactionItemsPage),
          matching: find.text('Simpan'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Periksa kembali rincian belanja'), findsOneWidget);
      expect(find.byType(TransactionItemsPage), findsOneWidget);
    }, timeout: const Timeout(Duration(seconds: 120)));
  });
}
