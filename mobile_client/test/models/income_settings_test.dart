import 'package:budget_pal/models/income_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromJson parses decimal and integer JSON numbers', () {
    final s = IncomeSettings.fromJson({
      'annualGross': 85000.00,
      'monthlyGross': 7083.33,
      'monthlyTakeHome': 5400,
    });
    expect(s.annualGross, 85000.0);
    expect(s.monthlyGross, 7083.33);
    expect(s.monthlyTakeHome, 5400.0);
  });
}
