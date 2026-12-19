import 'package:budget_pal/models/account.dart';
import 'package:budget_pal/models/income_source.dart';
import 'package:budget_pal/models/transaction.dart';
import 'package:budget_pal/models/user.dart';
import 'package:budget_pal/providers/income_source_provider.dart';
import 'package:budget_pal/providers/user_provider.dart';
import 'package:budget_pal/util/https_methods.dart';
import 'package:budget_pal/widgets/transactions/add_transaction_dialog.dart';
import 'package:budget_pal/widgets/transactions/edit_transaction_dialog.dart';
import 'package:budget_pal/widgets/transactions/transaction_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Http extends HttpsMethods {
  bool fail = false;
  @override
  Future<List<IncomeSource>> getIncomeSources(int userId) async {
    if (fail) throw Exception('boom');
    return [IncomeSource(id: 1, name: 'Salary'), IncomeSource(id: 2, name: 'Gig')];
  }
}

Account _account() => Account(
      id: 1,
      name: 'Checking',
      type: 'CHECKING',
      accountNumber: '1234',
      balance: 0,
    );

Future<void> _pump(WidgetTester tester, Widget child, {_Http? http}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final user = UserProvider()
    ..setUser(User(
      id: 1,
      firstname: 'A',
      lastname: 'B',
      email: 'a@b.c',
      accounts: [],
      budgets: [],
      recentTransactions: [],
    ));
  final sources = IncomeSourceProvider(http: http ?? _Http());
  await sources.load(1);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: user),
      ChangeNotifierProvider.value(value: sources),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  ));
  await tester.pump();
}

Transaction _tx({String type = 'INCOME', int? sourceId}) => Transaction(
      id: 5,
      accountId: 1,
      date: DateTime(2026, 1, 5),
      description: 'Pay',
      merchant: 'Acme',
      amount: 10,
      type: type,
      categoryId: 9,
      incomeSourceId: sourceId,
    );

Future<void> _selectType(WidgetTester tester, String type) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(type).last);
  await tester.pumpAndSettle();
}

void main() {
  const label = 'Income source (optional)';

  testWidgets('add dialog: picker only for INCOME, source cleared on EXPENSE',
      (tester) async {
    int? sent = -1;
    await _pump(
      tester,
      AddTransactionDialog(
        accounts: [_account()],
        onAdd: (a, d, desc, m, amt, type, c, s) async => sent = s,
      ),
    );
    expect(find.text(label), findsNothing);

    await _selectType(tester, 'INCOME');
    expect(find.text(label), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salary').last);
    await tester.pumpAndSettle();

    await _selectType(tester, 'EXPENSE');
    expect(find.text(label), findsNothing);
    await _selectType(tester, 'INCOME');
    expect(find.text('Salary'), findsNothing); // selection was cleared

    await tester.enterText(find.widgetWithText(TextFormField, 'Item/Title'), 'x');
    await tester.enterText(find.widgetWithText(TextFormField, 'Merchant'), 'y');
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '5');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add Transaction'));
    await tester.pumpAndSettle();
    expect(sent, isNull);
  });

  testWidgets('edit dialog: existing source preselected, no None option',
      (tester) async {
    await _pump(
      tester,
      EditTransactionDialog(
        transaction: _tx(sourceId: 1),
        accounts: [_account()],
        onEdit: (a, d, desc, m, amt, type, c, s) async {},
      ),
    );
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('A source can be changed, not removed.'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<int?>));
    await tester.pumpAndSettle();
    expect(find.text('None'), findsNothing);
  });

  testWidgets('edit dialog: tagged transaction sends its source on save',
      (tester) async {
    int? sent;
    await _pump(
      tester,
      EditTransactionDialog(
        transaction: _tx(sourceId: 2),
        accounts: [_account()],
        onEdit: (a, d, desc, m, amt, type, c, s) async => sent = s,
      ),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
    await tester.pumpAndSettle();
    expect(sent, 2);
  });

  testWidgets('picker shows retry on load error', (tester) async {
    await _pump(
      tester,
      AddTransactionDialog(
        accounts: [_account()],
        onAdd: (a, d, desc, m, amt, type, c, s) async {},
      ),
      http: _Http()..fail = true,
    );
    await _selectType(tester, 'INCOME');
    expect(find.text('Could not load income sources.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('list item shows source name for INCOME only', (tester) async {
    await _pump(tester, TransactionWidget(transaction: _tx(sourceId: 1)));
    expect(find.text('Salary'), findsOneWidget);
    await _pump(tester, TransactionWidget(transaction: _tx(sourceId: null)));
    expect(find.text('Salary'), findsNothing);
    await _pump(
      tester,
      TransactionWidget(transaction: _tx(type: 'EXPENSE', sourceId: 1)),
    );
    expect(find.text('Salary'), findsNothing);
  });
}
