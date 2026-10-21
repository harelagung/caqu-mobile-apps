import 'saw_alternative.dart';
import 'saw_criterion.dart';

class SawResult {
  const SawResult({
    required this.alternative,
    required this.raw,
    required this.normalised,
    required this.score,
    required this.rank,
  });

  final SawAlternative alternative;

  /// `share` is the ratio of this category to the month's total expense; the other criteria are
  /// counts or rupiah amounts.
  final Map<SawCriterion, num> raw;
  final Map<SawCriterion, double> normalised;
  final double score;
  final int rank;
}
