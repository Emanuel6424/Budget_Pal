import 'package:budget_pal/models/income_source.dart';
import 'package:budget_pal/providers/income_source_provider.dart';
import 'package:budget_pal/util/https_methods.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeSourcesHttp extends HttpsMethods {
  List<IncomeSource> server = [IncomeSource(id: 1, name: 'Salary')];
  int? failWith; // status code to throw
  bool failLoad = false;

  @override
  Future<List<IncomeSource>> getIncomeSources(int userId) async {
    if (failLoad) throw Exception('boom');
    return server;
  }

  @override
  Future<IncomeSource> createIncomeSource(int userId, String name) async {
    if (failWith != null) throw HttpStatusException(failWith!, 'x');
    return IncomeSource(id: 2, name: name);
  }

  @override
  Future<IncomeSource> renameIncomeSource(int u, int id, String name) async {
    if (failWith != null) throw HttpStatusException(failWith!, 'x');
    return IncomeSource(id: id, name: name);
  }

  @override
  Future<void> deleteIncomeSource(int userId, int sourceId) async {
    if (failWith != null) throw HttpStatusException(failWith!, 'x');
  }
}

void main() {
  test('load fills sources and nameFor resolves', () async {
    final p = IncomeSourceProvider(http: FakeSourcesHttp());
    await p.load(1);
    expect(p.sources.single.name, 'Salary');
    expect(p.nameFor(1), 'Salary');
    expect(p.nameFor(99), isNull);
    expect(p.nameFor(null), isNull);
  });

  test('load failure sets loadError', () async {
    final p = IncomeSourceProvider(http: FakeSourcesHttp()..failLoad = true);
    await p.load(1);
    expect(p.loadError, isNotNull);
    expect(p.sources, isEmpty);
  });

  test('add keeps list sorted; 409 maps to duplicate message', () async {
    final fake = FakeSourcesHttp();
    final p = IncomeSourceProvider(http: fake);
    await p.load(1);
    expect((await p.add(1, ' Bonus '))!.name, 'Bonus');
    expect(p.sources.map((s) => s.name), ['Bonus', 'Salary']);
    fake.failWith = 409;
    expect(await p.add(1, 'Salary'), isNull);
    expect(p.actionError, contains('already have'));
  });

  test('rename and remove update the list; 404 sets error', () async {
    final fake = FakeSourcesHttp();
    final p = IncomeSourceProvider(http: fake);
    await p.load(1);
    expect(await p.rename(1, 1, 'Paycheck'), isTrue);
    expect(p.nameFor(1), 'Paycheck');
    fake.failWith = 404;
    expect(await p.remove(1, 1), isFalse);
    expect(p.actionError, contains('no longer exists'));
    fake.failWith = null;
    expect(await p.remove(1, 1), isTrue);
    expect(p.sources, isEmpty);
  });
}
