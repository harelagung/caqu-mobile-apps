import 'dart:math';

import 'package:caqu/features/priority/domain/saw_alternative.dart';
import 'package:caqu/features/priority/domain/saw_calculator.dart';
import 'package:caqu/features/priority/domain/saw_criterion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const makanan = SawAlternative(
    name: 'Makanan',
    iconCode: 1,
    colorValue: 1,
    expense: 500000,
    previousExpense: 400000,
    frequency: 10,
    necessity: 5,
  );
  const hiburan = SawAlternative(
    name: 'Hiburan',
    iconCode: 2,
    colorValue: 2,
    expense: 300000,
    previousExpense: 100000,
    frequency: 3,
    necessity: 2,
  );
  const transport = SawAlternative(
    name: 'Transport',
    iconCode: 3,
    colorValue: 3,
    expense: 200000,
    previousExpense: 200000,
    frequency: 5,
    necessity: 5,
  );

  group('criteria', () {
    test('the four weights sum to one', () {
      final sum = SawCriterion.values.fold<double>(
        0,
        (total, criterion) => total + criterion.weight,
      );
      expect(sum, closeTo(1, 1e-9));
    });

    test('C4 is the only cost criterion', () {
      expect(SawCriterion.values.where((c) => c.direction == SawDirection.cost), [
        SawCriterion.necessity,
      ]);
    });
  });

  group('normalisation', () {
    test('a benefit maximum becomes 1 and the rest scale against it', () {
      final results = SawCalculator.rank([
        makanan,
        hiburan,
        transport,
      ], totalExpense: 1000000);

      final byName = {for (final result in results) result.alternative.name: result};
      expect(byName['Makanan']!.normalised[SawCriterion.share], 1);
      expect(byName['Hiburan']!.normalised[SawCriterion.share], closeTo(0.6, 1e-9));
      expect(byName['Transport']!.normalised[SawCriterion.share], closeTo(0.4, 1e-9));
      expect(byName['Makanan']!.normalised[SawCriterion.increase], closeTo(0.5, 1e-9));
      expect(byName['Hiburan']!.normalised[SawCriterion.increase], 1);
    });

    test('the lowest necessity becomes 1, because C4 is a cost', () {
      final results = SawCalculator.rank([
        makanan,
        hiburan,
        transport,
      ], totalExpense: 1000000);

      final byName = {for (final result in results) result.alternative.name: result};
      expect(byName['Hiburan']!.normalised[SawCriterion.necessity], 1);
      expect(byName['Makanan']!.normalised[SawCriterion.necessity], closeTo(0.4, 1e-9));
    });

    test('a zero increase scores zero rather than dividing by zero', () {
      final results = SawCalculator.rank([transport], totalExpense: 200000);
      expect(results.single.normalised[SawCriterion.increase], 0);
    });

    test('porsi and nominal give the same normalised value', () {
      final alternatives = [makanan, hiburan, transport];
      final results = SawCalculator.rank(alternatives, totalExpense: 1000000);
      final maxExpense = alternatives.map((a) => a.expense).reduce(max);

      for (final result in results) {
        expect(
          result.normalised[SawCriterion.share],
          closeTo(result.alternative.expense / maxExpense, 1e-9),
          reason: 'the month total cancels, so C1 may be stored either way',
        );
      }
    });
  });

  group('ranking', () {
    test('sorts by score descending and fills the rank', () {
      final results = SawCalculator.rank([
        transport,
        makanan,
        hiburan,
      ], totalExpense: 1000000);

      expect(results.map((r) => r.alternative.name), ['Makanan', 'Hiburan', 'Transport']);
      expect(results.map((r) => r.rank), [1, 2, 3]);
      expect(results.first.score, closeTo(0.72885, 1e-9));
      expect(results[1].score, closeTo(0.72463, 1e-9));
      expect(results.last.score, closeTo(0.32559, 1e-9));
    });

    test('a tied score falls back to expense, then to name', () {
      const alpha = SawAlternative(
        name: 'Alpha',
        iconCode: 1,
        colorValue: 1,
        expense: 100,
        previousExpense: 100,
        frequency: 1,
        necessity: 3,
      );
      const beta = SawAlternative(
        name: 'Beta',
        iconCode: 1,
        colorValue: 1,
        expense: 100,
        previousExpense: 100,
        frequency: 1,
        necessity: 3,
      );

      final results = SawCalculator.rank([beta, alpha], totalExpense: 200);
      expect(results.map((r) => r.alternative.name), ['Alpha', 'Beta']);
      expect(results.first.score, results.last.score);
    });

    test('an empty month returns no results', () {
      expect(SawCalculator.rank(const [], totalExpense: 0), isEmpty);
    });

    test('a decrease never becomes a negative increase', () {
      const cheaper = SawAlternative(
        name: 'Hemat',
        iconCode: 1,
        colorValue: 1,
        expense: 50000,
        previousExpense: 100000,
        frequency: 1,
        necessity: 3,
      );
      expect(cheaper.increase, 0);
    });
  });
}
