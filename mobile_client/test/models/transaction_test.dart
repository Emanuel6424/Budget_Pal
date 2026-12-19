import 'package:budget_pal/models/income_source.dart';
import 'package:budget_pal/models/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final base = {
    'id': 1,
    'accountId': 2,
    'date': '2026-01-05',
    'description': 'Pay',
    'merchant': 'Acme',
    'amount': 10,
    'type': 'INCOME',
    'categoryId': 9,
  };

  test('incomeSourceId parses when present and is null when missing', () {
    expect(Transaction.fromJson({...base, 'incomeSourceId': 7}).incomeSourceId, 7);
    expect(Transaction.fromJson({...base, 'incomeSourceId': null}).incomeSourceId, isNull);
    expect(Transaction.fromJson(base).incomeSourceId, isNull);
  });

  test('IncomeSource.fromJson', () {
    final s = IncomeSource.fromJson({'id': 1, 'name': 'Salary'});
    expect(s.id, 1);
    expect(s.name, 'Salary');
  });
}
