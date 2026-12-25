import 'dart:math' as math;

/// Buyer arithmetic used by the Tools screen. Estimates only.
abstract class Calculators {
  static double emi(double principal, double annualRatePct, int years) {
    final n = years * 12;
    if (principal <= 0 || n <= 0) return 0;
    final r = annualRatePct / 1200;
    if (r <= 0) return principal / n;
    final f = math.pow(1 + r, n);
    return principal * r * f / (f - 1);
  }

  /// Share of monthly income assumed to be available for loan instalments.
  static const double emiShare = 0.45;

  static double affordableLoan({
    required double monthlyIncome,
    required double existingEmi,
    required double annualRatePct,
    required int years,
  }) {
    final spare = monthlyIncome * emiShare - existingEmi;
    final perRupee = emi(1, annualRatePct, years);
    return spare <= 0 || perRupee <= 0 ? 0 : spare / perRupee;
  }

  /// Square feet in one unit.
  static const Map<String, double> areaUnits = {
    'Sq. ft': 1,
    'Sq. yard (gaj)': 9,
    'Sq. metre': 10.7639,
    'Cent': 435.6,
    'Gunta': 1089,
    'Acre': 43560,
  };

  static double convertArea(double value, String from, String to) =>
      value * areaUnits[from]! / areaUnits[to]!;
}
