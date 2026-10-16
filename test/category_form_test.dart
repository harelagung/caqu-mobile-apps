import 'package:caqu/design/app_theme.dart';
import 'package:caqu/features/category/domain/category.dart';
import 'package:caqu/features/category/domain/category_repository.dart';
import 'package:caqu/features/category/presentation/category_form_screen.dart';
import 'package:caqu/features/category/presentation/category_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockCategoryRepository extends Mock implements CategoryRepository {}

/// Both of T22's field errors. The duplicate one matters more than it looks: without the check the
/// user gets a `UNIQUE` constraint violation out of a save button instead of a sentence on the
/// field they are looking at.
void main() {
  late _MockCategoryRepository repository;

  setUpAll(() {
    registerFallbackValue(
      const Category(id: 0, nama: '', iconCode: 0, colorValue: 0, createdAt: 0),
    );
  });

  setUp(() {
    repository = _MockCategoryRepository();
  });

  Future<void> pumpForm(WidgetTester tester, {Category? category}) async {
    // Tall enough that the save button is laid out, so the test taps it instead of scrolling to
    // it. A 40-icon grid puts the button far past the default 600 dp viewport.
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [categoryRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.build(Brightness.light),
          home: CategoryFormScreen(category: category),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapSave(WidgetTester tester, {String label = 'Simpan Kategori'}) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('a name of only spaces is rejected as empty', (tester) async {
    when(() => repository.nameExists(any(), excludingId: any(named: 'excludingId')))
        .thenAnswer((_) async => false);

    await pumpForm(tester);
    await tester.enterText(find.byType(TextField), '   ');
    await tapSave(tester);

    expect(find.text('Nama kategori wajib diisi'), findsOneWidget);
    verifyNever(() => repository.insert(any()));
  });

  testWidgets('a name already in use is rejected on the field', (tester) async {
    when(() => repository.nameExists(any(), excludingId: any(named: 'excludingId')))
        .thenAnswer((_) async => true);

    await pumpForm(tester);
    await tester.enterText(find.byType(TextField), 'Makanan');
    await tapSave(tester);

    expect(find.text('Kategori sudah ada'), findsOneWidget);
    verifyNever(() => repository.insert(any()));
  });

  testWidgets('editing does not collide with the row being edited', (tester) async {
    when(() => repository.nameExists(any(), excludingId: any(named: 'excludingId')))
        .thenAnswer((_) async => false);

    await pumpForm(
      tester,
      category: Category(
        id: 7,
        nama: 'Makanan',
        iconCode: Icons.restaurant.codePoint,
        colorValue: 0xFFE07871,
        createdAt: 0,
      ),
    );

    await tapSave(tester, label: 'Simpan Perubahan');

    final captured = verify(() => repository.nameExists(captureAny(), excludingId: 7))
        .captured;
    expect(captured.single, 'Makanan');
  });
}
