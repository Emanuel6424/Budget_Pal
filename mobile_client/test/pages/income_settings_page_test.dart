import 'package:budget_pal/models/income_settings.dart';
import 'package:budget_pal/models/user.dart';
import 'package:budget_pal/pages/income_settings_page.dart';
import 'package:budget_pal/providers/income_settings_provider.dart';
import 'package:budget_pal/providers/user_provider.dart';
import 'package:budget_pal/util/https_methods.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeHttp extends HttpsMethods {
  IncomeSettings? current;
  bool failLoad = false;
  List<double>? saved;

  @override
  Future<IncomeSettings?> getIncomeSettings(int userId) async {
    if (failLoad) throw Exception('boom');
    return current;
  }

  @override
  Future<IncomeSettings> saveIncomeSettings(
    int userId,
    double annualGross,
    double monthlyTakeHome,
  ) async {
    saved = [annualGross, monthlyTakeHome];
    // Server computes monthlyGross; the fake returns a fixed value.
    return IncomeSettings(
      annualGross: annualGross,
      monthlyGross: 1234.56,
      monthlyTakeHome: monthlyTakeHome,
    );
  }
}

Future<void> _pump(WidgetTester tester, _FakeHttp fake) async {
  final userProvider = UserProvider()
    ..setUser(
      User(
        id: 1,
        firstname: 'A',
        lastname: 'B',
        email: 'a@b.c',
        accounts: [],
        budgets: [],
        recentTransactions: [],
      ),
    );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: userProvider),
        ChangeNotifierProvider(
          create: (_) => IncomeSettingsProvider(http: fake),
        ),
      ],
      child: const MaterialApp(home: IncomeSettingsPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('404 shows empty form', (tester) async {
    await _pump(tester, _FakeHttp());
    expect(find.text('Set your income to get started.'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('load failure shows error and retry', (tester) async {
    await _pump(tester, _FakeHttp()..failLoad = true);
    expect(find.text('Could not load income settings.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('existing settings fill the form', (tester) async {
    final fake = _FakeHttp()
      ..current = IncomeSettings(
        annualGross: 85000,
        monthlyGross: 7083.33,
        monthlyTakeHome: 5400,
      );
    await _pump(tester, fake);
    expect(find.text('85000.00'), findsOneWidget);
    expect(find.text('\$7,083.33'), findsOneWidget);
  });

  testWidgets('rejects 3 decimals via input filter and blank via validator', (
    tester,
  ) async {
    final fake = _FakeHttp();
    await _pump(tester, fake);
    await tester.enterText(find.byType(TextFormField).first, '1.234');
    expect(find.text('1.23'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Required'), findsOneWidget);
    expect(fake.saved, isNull);
  });

  testWidgets('save sends doubles and shows server monthly gross', (
    tester,
  ) async {
    final fake = _FakeHttp();
    await _pump(tester, fake);
    await tester.enterText(find.byType(TextFormField).at(0), '85000');
    await tester.enterText(find.byType(TextFormField).at(1), '5400.5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(fake.saved, [85000.0, 5400.5]);
    expect(find.text('\$1,234.56'), findsOneWidget);
  });
}
