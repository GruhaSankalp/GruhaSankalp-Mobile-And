import 'package:flutter_test/flutter_test.dart';
import 'package:gruhasankalp_mobile/core/utils/calculators.dart';

void main() {
  test('EMI for a 20 year loan', () {
    expect(Calculators.emi(5000000, 8.5, 20), closeTo(43391, 1));
  });

  test('affordable loan inverts the EMI and never goes negative', () {
    final loan = Calculators.affordableLoan(
        monthlyIncome: 100000, existingEmi: 0, annualRatePct: 8.5, years: 20);
    expect(Calculators.emi(loan, 8.5, 20), closeTo(45000, 0.01));
    expect(
        Calculators.affordableLoan(
            monthlyIncome: 10000, existingEmi: 50000, annualRatePct: 8.5, years: 20),
        0);
  });

  test('area units convert through square feet', () {
    expect(Calculators.convertArea(1, 'Acre', 'Gunta'), 40);
    expect(Calculators.convertArea(200, 'Sq. yard (gaj)', 'Sq. ft'), 1800);
  });
}
