import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/period_calculator.dart';
import 'package:hisaab/core/usecases/use_case.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_budget_settings_repository.dart';
import '../../fakes/fake_clock.dart';
import '../../fakes/fake_ledger_repository.dart';
import '../../fakes/fake_recurring_repository.dart';
import '../../fakes/fake_shares_repository.dart';
import 'worked_example.dart';

/// The spec §4.2 story on the worked example: a ₹2,400 dinner today, split with Rahul, Priya and
/// Amit at ₹600 each, on fakes linked so share and payback writes reach [summary].
final class SplitDinner {
  SplitDinner()
    : ledger = FakeLedgerRepository(<Entry>[...WorkedExample.entries, dinner]),
      clock = FakeClock(WorkedExample.now) {
    shares = FakeSharesRepository(ledger: ledger);
    _getSummary = GetCycleSummary(
      ledger: ledger,
      recurring: FakeRecurringRepository(WorkedExample.rules),
      settings: FakeBudgetSettingsRepository(),
      periods: const PeriodCalculator(),
      clock: clock,
    );
  }

  /// The dinner, saved today and not split yet.
  static final Entry dinner = Entry(
    id: 500,
    amount: Money.fromMajor(2400),
    kind: EntryKind.spent,
    categoryId: 1,
    date: WorkedExample.today,
    createdAt: WorkedExample.now,
  );

  final FakeLedgerRepository ledger;
  final FakeClock clock;
  late final FakeSharesRepository shares;
  late final GetCycleSummary _getSummary;

  /// Adds the three people and splits the dinner ₹600 each; returns their ids, Rahul first.
  Future<List<int>> split() async {
    final List<int> ids = <int>[
      for (final String name in <String>['Rahul', 'Priya', 'Amit'])
        (await shares.personNamed(name).run()).getOrElse((Failure f) => fail(f.message)).id,
    ];
    await shares
        .setShares(dinner.id, ids.map((int id) => EntryShare(personId: id, amount: Money.fromMajor(600))).toList())
        .run();
    return ids;
  }

  /// The cycle summary as of now.
  Future<CycleSummary> summary() async =>
      (await _getSummary(const NoParams()).run()).getOrElse((Failure f) => fail(f.message));

  /// What each person still owes, read through [GetComingBack].
  Future<List<PersonBalance>> balances() async =>
      (await GetComingBack(shares: shares)(const NoParams()).run()).getOrElse((Failure f) => fail(f.message));

  /// Closes the ledger's change stream.
  Future<void> dispose() => ledger.dispose();
}
