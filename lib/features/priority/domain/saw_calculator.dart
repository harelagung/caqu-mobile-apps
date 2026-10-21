import 'dart:math';

import 'saw_alternative.dart';
import 'saw_criterion.dart';
import 'saw_result.dart';

abstract final class SawCalculator {
  static List<SawResult> rank(
    List<SawAlternative> alternatives, {
    required int totalExpense,
  }) {
    if (alternatives.isEmpty) return const [];

    final rows = [
      for (final alternative in alternatives)
        (
          alternative: alternative,
          raw: <SawCriterion, num>{
            SawCriterion.share: totalExpense == 0
                ? 0.0
                : alternative.expense / totalExpense,
            SawCriterion.increase: alternative.increase,
            SawCriterion.frequency: alternative.frequency,
            SawCriterion.necessity: alternative.necessity,
          },
        ),
    ];

    final maximum = <SawCriterion, num>{};
    final minimum = <SawCriterion, num>{};
    for (final criterion in SawCriterion.values) {
      final values = [for (final row in rows) row.raw[criterion]!];
      maximum[criterion] = values.reduce(max);
      minimum[criterion] = values.reduce(min);
    }

    double normalise(SawCriterion criterion, num value) {
      if (criterion.direction == SawDirection.benefit) {
        final top = maximum[criterion]!;
        return top == 0 ? 0 : value / top;
      }
      final bottom = minimum[criterion]!;
      return value == 0 ? 0 : bottom / value;
    }

    final results = [
      for (final row in rows)
        SawResult(
          alternative: row.alternative,
          raw: row.raw,
          normalised: {
            for (final criterion in SawCriterion.values)
              criterion: normalise(criterion, row.raw[criterion]!),
          },
          score: SawCriterion.values.fold<double>(
            0,
            (sum, criterion) =>
                sum + criterion.weight * normalise(criterion, row.raw[criterion]!),
          ),
          rank: 0,
        ),
    ];

    results.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byExpense = b.alternative.expense.compareTo(a.alternative.expense);
      if (byExpense != 0) return byExpense;
      return a.alternative.name.compareTo(b.alternative.name);
    });

    return [
      for (var index = 0; index < results.length; index++)
        SawResult(
          alternative: results[index].alternative,
          raw: results[index].raw,
          normalised: results[index].normalised,
          score: results[index].score,
          rank: index + 1,
        ),
    ];
  }
}
