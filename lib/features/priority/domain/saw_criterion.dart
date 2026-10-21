enum SawDirection { benefit, cost }

/// The four criteria and the questionnaire weights. The weights come from the Likert scores
/// (57, 53, 52, 53 out of 215) and sum to 1; `saw_calculator_test.dart` asserts that.
enum SawCriterion {
  share('C1', 'Porsi pengeluaran', SawDirection.benefit, 0.2651),
  increase('C2', 'Kenaikan nominal', SawDirection.benefit, 0.2465),
  frequency('C3', 'Frekuensi transaksi', SawDirection.benefit, 0.2419),
  necessity('C4', 'Tingkat kebutuhan', SawDirection.cost, 0.2465);

  const SawCriterion(this.code, this.label, this.direction, this.weight);

  final String code;
  final String label;
  final SawDirection direction;
  final double weight;
}
