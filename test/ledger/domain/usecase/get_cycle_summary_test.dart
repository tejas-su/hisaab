import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/month_start.dart';
import 'package:hisaab/core/time/pay_cycle.dart';
import 'package:hisaab/core/time/period_calculator.dart';
import 'package:hisaab/core/usecases/use_case.dart';
import 'package:hisaab/ledger/domain/entities/amount_mode.dart';
import 'package:hisaab/ledger/domain/entities/bill_skip.dart';
import 'package:hisaab/ledger/domain/entities/budget_settings.dart';
import 'package:hisaab/ledger/domain/entities/cycle_state.dart';
import 'package:hisaab/ledger/domain/entities/cycle_summary.dart';
import 'package:hisaab/ledger/domain/entities/entry.dart';
import 'package:hisaab/ledger/domain/entities/entry_kind.dart';
import 'package:hisaab/ledger/domain/entities/entry_share.dart';
import 'package:hisaab/ledger/domain/entities/paid_back.dart';
import 'package:hisaab/ledger/domain/entities/range_forecast.dart';
import 'package:hisaab/ledger/domain/entities/recurring_rule.dart';
import 'package:hisaab/ledger/domain/entities/frequency.dart';
import 'package:hisaab/ledger/domain/entities/schedule.dart';
import 'package:hisaab/ledger/domain/entities/week_day.dart';
import 'package:hisaab/ledger/domain/entities/yesterday_saving.dart';
import 'package:hisaab/ledger/domain/usecase/get_cycle_summary.dart';
import 'package:hisaab/ledger/domain/usecase/pin_carry_start.dart';
import 'package:hisaab/core/time/pay_switch.dart';
import 'package:hisaab/core/time/pay_rule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../helpers/fakes/fake_budget_settings_repository.dart';
import '../../../helpers/fakes/fake_clock.dart';
import '../../../helpers/fakes/fake_ledger_repository.dart';
import '../../../helpers/fakes/fake_recurring_repository.dart';
import '../../../helpers/fixtures/ledger/worked_example.dart';

void main() {
  late FakeLedgerRepository ledger;
  late FakeRecurringRepository recurring;
  late FakeBudgetSettingsRepository settings;
  late FakeClock clock;
  late GetCycleSummary getCycleSummary;

  setUp(() {
    ledger = FakeLedgerRepository(WorkedExample.entries);
    recurring = FakeRecurringRepository(WorkedExample.rules);
    settings = FakeBudgetSettingsRepository();
    clock = FakeClock(WorkedExample.now);
    getCycleSummary = GetCycleSummary(
      ledger: ledger,
      recurring: recurring,
      settings: settings,
      periods: const PeriodCalculator(),
      clock: clock,
    );
  });

  tearDown(() => ledger.dispose());

  Future<CycleSummary> summary() async =>
      (await getCycleSummary(const NoParams()).run()).getOrElse((Failure failure) => fail(failure.message));

  void addEntry(int rupees, CalendarDate date, {EntryKind kind = EntryKind.spent, int? recurringId, CalendarDate? savedOn}) {
    final CalendarDate saved = savedOn ?? date;
    ledger.entries.add(
      Entry(
        id: 100 + ledger.entries.length,
        amount: Money.fromMajor(rupees),
        kind: kind,
        categoryId: 1,
        date: date,
        createdAt: DateTime(saved.year, saved.month, saved.day, 12),
        recurringId: recurringId,
      ),
    );
  }

  void setToday(CalendarDate day) => clock.current = DateTime(day.year, day.month, day.day, 10);

  group('GetCycleSummary', () {
    test('reproduces the SPEC worked example from ledger data', () async {
      final CycleSummary result = await summary();
      expect(result.cycle, const PayCycle(start: CalendarDate(2026, 10, 4), end: CalendarDate(2026, 11, 3)));
      expect(result.pool, Money.fromMajor(16650));
      expect(result.todayShare, Money.fromMajor(1850));
      expect(result.safeToday, Money.fromMajor(1430));
      expect(result.state, const OnTrack());
      expect(result.forecast, LastsTillPayday(Money.fromMajor(9300)));
    });

    test('allows entries back to the start of the previous cycle (BR-10)', () async {
      expect((await summary()).earliestEntryDate, const CalendarDate(2026, 9, 4));
    });

    test('a bill not yet posted but due after the cycle is not counted', () async {
      // Rent's next date (5 Nov) is after the cycle ends (3 Nov), so B is only electricity.
      expect((await summary()).pool, Money.fromMajor(16650));
    });

    test('a bill whose next date was missed still counts its later dates in the cycle', () async {
      recurring.rules = <RecurringRule>[
        WorkedExample.salary,
        RecurringRule(
          id: 3,
          label: 'Electricity',
          amount: Money.fromMajor(1200),
          kind: WorkedExample.electricity.kind,
          categoryId: WorkedExample.electricity.categoryId,
          schedule: WorkedExample.electricity.schedule,
          nextDue: const CalendarDate(2026, 9, 29),
        ),
      ];
      expect((await summary()).pool, Money.fromMajor(16650));
    });

    test('My month starts on the 1st: cycles follow the calendar month', () async {
      settings.settings = const BudgetSettings(monthStart: MonthStart.firstOfMonth);
      final CycleSummary result = await summary();
      expect(result.cycle, const PayCycle(start: CalendarDate(2026, 10, 1), end: CalendarDate(2026, 10, 31)));
      expect(result.earliestEntryDate, const CalendarDate(2026, 9, 1));
      expect(result.endsAtMonthEnd, isTrue);
    });

    test('a payday cycle does not end at month end (D116)', () async {
      expect((await summary()).endsAtMonthEnd, isFalse);
    });

    test('no salary rule: calendar month, and no income is the NoIncome state (E10)', () async {
      recurring.rules = <RecurringRule>[];
      ledger.entries.removeWhere((Entry e) => e.recurringId == 1);
      final CycleSummary result = await summary();
      expect(result.cycle.start, const CalendarDate(2026, 10, 1));
      expect(result.state, const NoIncome());
    });

    test('money saved earlier in the cycle reduces the pool (D120)', () async {
      addEntry(1650, const CalendarDate(2026, 10, 10), kind: EntryKind.saved);
      expect((await summary()).pool, Money.fromMajor(15000));
    });

    final List<(String, void Function())> failures = <(String, void Function())>[
      ('settings', () => settings.failure = DatabaseFailure('settings')),
      ('rules', () => recurring.failure = DatabaseFailure('rules')),
      ('entries', () => ledger.failure = DatabaseFailure('entries')),
    ];
    for (final (String name, void Function() breakIt) in failures) {
      test('returns DatabaseFailure when reading $name fails', () async {
        breakIt();
        final Either<Failure, CycleSummary> result = await getCycleSummary(const NoParams()).run();
        expect(result.getLeft().toNullable(), isA<DatabaseFailure>());
      });
    }
  });

  group('GetCycleSummary — savings (D120)', () {
    RecurringRule rdOn(int day, CalendarDate nextDue) => RecurringRule(
          id: WorkedExample.rd.id,
          label: WorkedExample.rd.label,
          amount: WorkedExample.rd.amount,
          kind: EntryKind.saved,
          categoryId: WorkedExample.rd.categoryId,
          schedule: Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 10, day)),
          nextDue: nextDue,
        );

    test('an RD posted on the 10th leaves ₹1,294 for today', () async {
      recurring.rules = <RecurringRule>[...WorkedExample.rules, WorkedExample.rd];
      addEntry(5000, const CalendarDate(2026, 10, 10), kind: EntryKind.saved, recurringId: WorkedExample.rd.id);
      final CycleSummary s = await summary();
      expect(s.pool, Money.fromMajor(11650));
      expect(s.todayShare, Money.fromMajor(1294));
      expect(s.safeToday, Money.fromMajor(874));
      expect(s.spentToday, Money.fromMajor(420));
    });

    test('the pool doesn\'t move on the RD\'s day', () async {
      setToday(const CalendarDate(2026, 10, 25));
      recurring.rules = <RecurringRule>[...WorkedExample.rules, rdOn(26, const CalendarDate(2026, 10, 26))];
      expect((await summary()).pool, Money.fromMajor(11650));
      setToday(const CalendarDate(2026, 10, 26));
      recurring.rules = <RecurringRule>[...WorkedExample.rules, rdOn(26, const CalendarDate(2026, 11, 26))];
      addEntry(5000, const CalendarDate(2026, 10, 26), kind: EntryKind.saved, recurringId: WorkedExample.rd.id);
      expect((await summary()).pool, Money.fromMajor(11650));
    });

    test('₹500 put in today: share ₹1,294, tomorrow ₹1,341', () async {
      recurring.rules = <RecurringRule>[...WorkedExample.rules, WorkedExample.rd];
      addEntry(5000, const CalendarDate(2026, 10, 10), kind: EntryKind.saved, recurringId: WorkedExample.rd.id);
      addEntry(500, WorkedExample.today, kind: EntryKind.saved);
      final CycleSummary s = await summary();
      expect(s.todayShare, Money.fromMajor(1294));
      expect(s.tomorrowShare, Option<Money>.of(Money.fromMajor(1341)));
      expect(s.spentToday, Money.fromMajor(420));
      expect(s.spentThisWeek, Money.fromMajor(420));
    });

    test('an RD posted today was still to come yesterday (BR-8)', () async {
      setToday(const CalendarDate(2026, 10, 27));
      recurring.rules = <RecurringRule>[...WorkedExample.rules, rdOn(27, const CalendarDate(2026, 11, 27))];
      addEntry(5000, const CalendarDate(2026, 10, 27), kind: EntryKind.saved, recurringId: WorkedExample.rd.id);
      expect(
        (await summary()).savedYesterday,
        Option<YesterdaySaving>.of(YesterdaySaving(saved: Money.fromMajor(874), eachDayMore: Money.fromMajor(109))),
      );
    });

    test('deleting this month\'s posted RD gives its money back and nothing re-posts it', () async {
      recurring.rules = <RecurringRule>[...WorkedExample.rules, WorkedExample.rd];
      final CycleSummary s = await summary();
      expect(s.pool, Money.fromMajor(16650));
      expect(s.todayShare, Money.fromMajor(1850));
    });
  });

  group('GetCycleSummary — changing and card bills (D123)', () {
    const CalendarDate oct26 = CalendarDate(2026, 10, 26);
    RecurringRule bill(AmountMode mode, {CalendarDate due = oct26, int rupees = 1200}) => RecurringRule(
          id: 3,
          label: mode == AmountMode.card ? 'Credit card' : 'Electricity',
          amount: Money.fromMajor(rupees),
          kind: EntryKind.spent,
          categoryId: 5,
          schedule: Schedule(frequency: Frequency.monthly, anchor: due),
          nextDue: due,
          amountMode: mode,
        );
    void useRules(RecurringRule extra) => recurring.rules = <RecurringRule>[WorkedExample.salary, WorkedExample.rent, extra];

    test('a changing bill due today waits at its estimate (spec example 2)', () async {
      useRules(bill(AmountMode.varies));
      final CycleSummary result = await summary();
      expect(result.pool, Money.fromMajor(16650));
      expect(result.todayShare, Money.fromMajor(1850));
      expect(result.safeToday, Money.fromMajor(1430));
      expect(result.waitingBills.single.date, oct26);
    });

    test('entering it moves it from B to today\'s bills: ₹1,401 (spec example 2)', () async {
      useRules(bill(AmountMode.varies));
      addEntry(1460, oct26, recurringId: 3);
      final CycleSummary result = await summary();
      expect(result.pool, Money.fromMajor(16390));
      expect(result.todayShare, Money.fromMajor(1821));
      expect(result.safeToday, Money.fromMajor(1401));
      expect(result.waitingBills, isEmpty);
    });

    test('deleting an entered bill puts it back in B and on the waiting list', () async {
      useRules(bill(AmountMode.varies));
      addEntry(1460, oct26, recurringId: 3);
      await summary();
      ledger.entries.removeWhere((Entry e) => e.recurringId == 3);
      final CycleSummary result = await summary();
      expect(result.pool, Money.fromMajor(16650));
      expect(result.todayShare, Money.fromMajor(1850));
      expect(result.waitingBills, hasLength(1));
    });

    test('a card bill paid today leaves pool, share and hero unchanged (spec example 4)', () async {
      useRules(bill(AmountMode.card, rupees: 8000));
      final CycleSummary waiting = await summary();
      addEntry(8000, oct26, kind: EntryKind.cardPaid, recurringId: 3);
      final CycleSummary paid = await summary();
      expect(waiting.pool, Money.fromMajor(17850));
      expect(paid.pool, waiting.pool);
      expect(paid.todayShare, waiting.todayShare);
      expect(paid.spentToday, waiting.spentToday);
      expect(paid.safeToday, waiting.safeToday);
      expect(waiting.waitingBills, hasLength(1));
      expect(paid.waitingBills, isEmpty);
    });

    test('a card bill due later is never reserved', () async {
      useRules(bill(AmountMode.card, due: const CalendarDate(2026, 10, 30), rupees: 8000));
      expect((await summary()).pool, Money.fromMajor(17850));
    });

    test('a skipped bill leaves B and stops waiting', () async {
      useRules(bill(AmountMode.varies));
      recurring.skips = const <BillSkip>[BillSkip(ruleId: 3, date: oct26)];
      final CycleSummary result = await summary();
      expect(result.pool, Money.fromMajor(17850));
      expect(result.waitingBills, isEmpty);
    });

    test('a future changing bill is in B at its estimate and not waiting', () async {
      useRules(bill(AmountMode.varies, due: const CalendarDate(2026, 10, 30)));
      final CycleSummary result = await summary();
      expect(result.pool, Money.fromMajor(16650));
      expect(result.waitingBills, isEmpty);
    });

    test('a day moved later after this month was entered reserves nothing more', () async {
      useRules(bill(AmountMode.varies, due: const CalendarDate(2026, 10, 30)));
      addEntry(1460, const CalendarDate(2026, 10, 20), recurringId: 3);
      final CycleSummary result = await summary();
      expect(result.pool, Money.fromMajor(17850 - 1460));
      expect(result.waitingBills, isEmpty);
    });

    test('an entry from earlier in the month, in the last cycle, still answers a moved day', () async {
      useRules(bill(AmountMode.varies, due: oct26).copyWith(
        schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 11, 5)),
        nextDue: const CalendarDate(2026, 11, 5),
      ));
      setToday(const CalendarDate(2026, 11, 5));
      addEntry(45000, const CalendarDate(2026, 11, 4), kind: EntryKind.got);
      addEntry(1460, const CalendarDate(2026, 11, 1), recurringId: 3);
      final CycleSummary result = await summary();
      expect(result.waitingBills, isEmpty);
    });

    test('returns DatabaseFailure when reading skips fails', () async {
      useRules(bill(AmountMode.varies));
      recurring.skipsFailure = DatabaseFailure('skips');
      expect((await getCycleSummary(const NoParams()).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });

  group('GetCycleSummary — bills on their day (D119)', () {
    // Thu 29 Oct, electricity ₹1,200 posted today. S_prev = ₹27,570 (₹27,150 + the ₹420 of 26 Oct);
    // rent is next due 5 Nov, after the cycle, so B = 0.
    // D119: P = 45,000 − 27,570 − 1,200 = 16,230 over 6 days → A = ₹2,705, spent today ₹0.
    // Old rule: A = floor(17,430 / 6) = ₹2,905 with ₹1,200 "spent today", so the hero read ₹1,705.
    test('a bill posted on its day comes out of the pool, not today (worked example, 29 Oct)', () async {
      setToday(const CalendarDate(2026, 10, 29));
      addEntry(1200, const CalendarDate(2026, 10, 29), recurringId: WorkedExample.electricity.id);
      recurring.rules = <RecurringRule>[
        WorkedExample.salary,
        WorkedExample.rent,
        WorkedExample.electricity.copyWith(nextDue: const CalendarDate(2026, 11, 29)),
      ];
      final CycleSummary s = await summary();
      expect(s.todayShare, Money.fromMajor(2705));
      expect(s.spentToday, Money.zero);
    });

    test('salary posted today is income, not a bill', () async {
      final Money poolBefore = (await summary()).pool;
      addEntry(5000, WorkedExample.today, kind: EntryKind.got, recurringId: WorkedExample.salary.id);
      final CycleSummary s = await summary();
      expect(s.spentToday, Money.fromMajor(420));
      expect(s.pool, poolBefore + Money.fromMajor(5000));
    });

    test('a bill posted on a past day still counts in spent before', () async {
      addEntry(1200, const CalendarDate(2026, 10, 20));
      final CycleSummary typed = await summary();
      ledger.entries.removeLast();
      addEntry(1200, const CalendarDate(2026, 10, 20), recurringId: WorkedExample.electricity.id);
      final CycleSummary posted = await summary();
      expect(posted.pool, typed.pool);
      expect(posted.todayShare, typed.todayShare);
    });

    test('this week leaves out bills posted this week', () async {
      addEntry(1200, WorkedExample.today, recurringId: WorkedExample.electricity.id);
      expect((await summary()).spentThisWeek, Money.fromMajor(420));
    });

    test('a past week day with a bill posted on it shows only typed spending', () async {
      setToday(const CalendarDate(2026, 10, 28));
      addEntry(1200, const CalendarDate(2026, 10, 27), recurringId: WorkedExample.electricity.id);
      final List<WeekDay> week = (await summary()).week;
      expect(week[1].date, const CalendarDate(2026, 10, 27));
      expect(week[1].spent, Money.zero);
    });
  });

  group('GetCycleSummary — this week (FR-HO-2)', () {
    test('worked example: 7 × ₹1,850 − ₹420 = ₹12,530 safe this week', () async {
      expect((await summary()).safeThisWeek, Money.fromMajor(12530));
    });

    test('Monday is the week start, so Sunday\'s spending is last week\'s', () async {
      addEntry(500, const CalendarDate(2026, 10, 25));
      expect((await summary()).spentThisWeek, Money.fromMajor(420));
    });

    test('entries dated after today are not counted yet', () async {
      setToday(const CalendarDate(2026, 10, 19));
      expect((await summary()).spentThisWeek, Money.zero);
    });

    test('counts every day from Monday to today', () async {
      setToday(const CalendarDate(2026, 10, 28));
      addEntry(300, const CalendarDate(2026, 10, 27));
      addEntry(100, const CalendarDate(2026, 10, 28));
      expect((await summary()).spentThisWeek, Money.fromMajor(820));
    });

    test('a week that began in the last cycle counts only this cycle\'s days', () async {
      // Sun 4 Oct is payday; that week's Monday (28 Sep) was in the previous cycle.
      setToday(const CalendarDate(2026, 10, 4));
      addEntry(700, const CalendarDate(2026, 10, 1));
      expect((await summary()).spentThisWeek, Money.zero);
    });

    test('Got entries never count as spent', () async {
      addEntry(900, WorkedExample.today, kind: EntryKind.got);
      expect((await summary()).spentThisWeek, Money.fromMajor(420));
    });
  });

  group('GetCycleSummary — week days as they stood (BR-6a)', () {
    Future<Money> shareOn(CalendarDate day) async {
      setToday(day);
      return (await summary()).todayShare;
    }

    test('worked example, a Monday: the week is today alone, with its share and spending', () async {
      expect((await summary()).week, <WeekDay>[
        WeekDay(date: WorkedExample.today, spent: Money.fromMajor(420), share: Money.fromMajor(1850)),
      ]);
    });

    test('each past day keeps the share it had on that day, and its own spending', () async {
      addEntry(2310, const CalendarDate(2026, 10, 27));
      addEntry(980, const CalendarDate(2026, 10, 28));
      final List<Money> shares = <Money>[
        await shareOn(const CalendarDate(2026, 10, 26)),
        await shareOn(const CalendarDate(2026, 10, 27)),
        await shareOn(const CalendarDate(2026, 10, 28)),
      ];
      setToday(const CalendarDate(2026, 10, 28));
      final List<WeekDay> week = (await summary()).week;
      expect(week.map((WeekDay d) => d.date), const <CalendarDate>[
        CalendarDate(2026, 10, 26),
        CalendarDate(2026, 10, 27),
        CalendarDate(2026, 10, 28),
      ]);
      expect(week.map((WeekDay d) => d.share), shares);
      expect(week.map((WeekDay d) => d.spent), <Money>[Money.fromMajor(420), Money.fromMajor(2310), Money.fromMajor(980)]);
    });

    test('the last day is today, matching the hero', () async {
      setToday(const CalendarDate(2026, 10, 28));
      final CycleSummary result = await summary();
      expect(result.week.last, WeekDay(date: result.today, spent: result.spentToday, share: result.todayShare));
    });

    test('a bill posted after a past day was still due on it', () async {
      final Money monday = await shareOn(WorkedExample.today);
      setToday(const CalendarDate(2026, 10, 29));
      addEntry(1200, const CalendarDate(2026, 10, 29), recurringId: WorkedExample.electricity.id);
      recurring.rules = <RecurringRule>[
        WorkedExample.salary,
        WorkedExample.rent,
        RecurringRule(
          id: WorkedExample.electricity.id,
          label: WorkedExample.electricity.label,
          amount: WorkedExample.electricity.amount,
          kind: WorkedExample.electricity.kind,
          categoryId: WorkedExample.electricity.categoryId,
          schedule: WorkedExample.electricity.schedule,
          nextDue: const CalendarDate(2026, 11, 29),
        ),
      ];
      expect((await summary()).week.first.share, monday);
    });

    test('money that came in after a past day was not part of its share', () async {
      final Money monday = await shareOn(WorkedExample.today);
      addEntry(900, const CalendarDate(2026, 10, 27), kind: EntryKind.got);
      setToday(const CalendarDate(2026, 10, 28));
      expect((await summary()).week.first.share, monday);
    });

    test('a back-dated entry changes that day and the days after it, not the days before', () async {
      setToday(const CalendarDate(2026, 10, 28));
      final List<WeekDay> before = (await summary()).week;
      addEntry(600, const CalendarDate(2026, 10, 27));
      final List<WeekDay> after = (await summary()).week;
      expect(after[0], before[0]);
      expect(after[1].spent, before[1].spent + Money.fromMajor(600));
      expect(after[2].share, isNot(before[2].share));
    });

    test('a week across a month end runs Monday to today', () async {
      setToday(const CalendarDate(2026, 11, 1));
      expect((await summary()).week.map((WeekDay d) => d.date), <CalendarDate>[
        for (int i = 0; i < 7; i++) const CalendarDate(2026, 10, 26).addDays(i),
      ]);
    });

    test('a week that began in the last cycle starts at the cycle start', () async {
      setToday(const CalendarDate(2026, 10, 4));
      expect((await summary()).week.map((WeekDay d) => d.date), const <CalendarDate>[CalendarDate(2026, 10, 4)]);
    });

    test('entries dated after today are not in the week', () async {
      addEntry(500, const CalendarDate(2026, 10, 27));
      expect((await summary()).week.map((WeekDay d) => d.date), const <CalendarDate>[WorkedExample.today]);
    });
  });

  group('GetCycleSummary — saved yesterday (BR-8)', () {
    test('worked example: nothing spent on Sun 25 Oct saves its ₹1,665 share, ₹185 more a day', () async {
      expect(
        (await summary()).savedYesterday,
        Option<YesterdaySaving>.of(YesterdaySaving(saved: Money.fromMajor(1665), eachDayMore: Money.fromMajor(185))),
      );
    });

    test('yesterday\'s spending is taken off yesterday\'s share', () async {
      addEntry(1365, const CalendarDate(2026, 10, 25));
      expect((await summary()).savedYesterday.map((YesterdaySaving s) => s.saved), Option<Money>.of(Money.fromMajor(300)));
    });

    test('money that came in today was not part of yesterday\'s share', () async {
      addEntry(900, WorkedExample.today, kind: EntryKind.got);
      expect((await summary()).savedYesterday.map((YesterdaySaving s) => s.saved), Option<Money>.of(Money.fromMajor(1665)));
    });

    test('a bill posted today was still due yesterday', () async {
      // Thu 29 Oct: electricity posted today. Yesterday P = 45,000 − 1,200 − 27,570 over 7 days.
      setToday(const CalendarDate(2026, 10, 29));
      addEntry(1200, const CalendarDate(2026, 10, 29), recurringId: WorkedExample.electricity.id);
      recurring.rules = <RecurringRule>[
        WorkedExample.salary,
        WorkedExample.rent,
        RecurringRule(
          id: WorkedExample.electricity.id,
          label: WorkedExample.electricity.label,
          amount: WorkedExample.electricity.amount,
          kind: WorkedExample.electricity.kind,
          categoryId: WorkedExample.electricity.categoryId,
          schedule: WorkedExample.electricity.schedule,
          nextDue: const CalendarDate(2026, 11, 29),
        ),
      ];
      expect(
        (await summary()).savedYesterday,
        Option<YesterdaySaving>.of(YesterdaySaving(saved: Money.fromMajor(2318), eachDayMore: Money.fromMajor(386))),
      );
    });

    test('overspending yesterday shows no note', () async {
      addEntry(2000, const CalendarDate(2026, 10, 25));
      expect((await summary()).savedYesterday, const Option<YesterdaySaving>.none());
    });

    // A mid-cycle install: onboarding back-posts salary to 4 Oct, but every entry is saved at [at].
    void allSavedAt(DateTime at) => ledger.entries.replaceRange(0, ledger.entries.length, <Entry>[
          for (final Entry e in WorkedExample.entries)
            Entry(
              id: e.id,
              amount: e.amount,
              kind: e.kind,
              categoryId: e.categoryId,
              date: e.date,
              createdAt: at,
              recurringId: e.recurringId,
            ),
        ]);

    test('first used today: yesterday wasn\'t tracked, so no note', () async {
      allSavedAt(WorkedExample.now);
      expect((await summary()).savedYesterday, const Option<YesterdaySaving>.none());
    });

    test('first used late yesterday: the note shows', () async {
      allSavedAt(DateTime(2026, 10, 25, 23, 50));
      expect((await summary()).savedYesterday.isSome(), isTrue);
    });

    test('on payday yesterday was the last cycle, so no note', () async {
      setToday(const CalendarDate(2026, 10, 4));
      expect((await summary()).savedYesterday, const Option<YesterdaySaving>.none());
    });
  });

  group('GetCycleSummary — a changed payday (BR-1a, D140)', () {
    CycleSummary right(Either<Failure, CycleSummary> result) => result.getOrElse((Failure f) => fail('unexpected $f'));

    test('preview: payday to the 25th bridges to 24 Nov, and rent on 5 Nov comes out of it', () async {
      final CycleSummary summary = right(await getCycleSummary.preview(const MonthlyOnDay(25)).run());
      expect(summary.cycle, const PayCycle(start: CalendarDate(2026, 10, 4), end: CalendarDate(2026, 11, 24)));
      expect(summary.todayShare, Money.fromMajor(281));
    });

    test('preview: payday to the 1st ends this cycle on 31 Oct', () async {
      final CycleSummary summary = right(await getCycleSummary.preview(const MonthlyOnDay(1)).run());
      expect(summary.cycle.end, const CalendarDate(2026, 10, 31));
      expect(summary.todayShare, Money.fromMajor(2775));
    });

    test('preview: the same rule changes nothing', () async {
      final CycleSummary now = right(await getCycleSummary(const NoParams()).run());
      expect(right(await getCycleSummary.preview(const MonthlyOnDay(4)).run()), now);
    });

    test('a stored switch shapes today\'s cycle', () async {
      settings.settings = const BudgetSettings(
        paySwitches: <PaySwitch>[PaySwitch(on: CalendarDate(2026, 10, 26), from: MonthlyOnDay(25))],
      );
      final CycleSummary summary = right(await getCycleSummary(const NoParams()).run());
      expect(summary.cycle, const PayCycle(start: CalendarDate(2026, 10, 25), end: CalendarDate(2026, 11, 3)));
    });

    test('preview passes a settings failure through', () async {
      settings.failure = DatabaseFailure('boom');
      expect((await getCycleSummary.preview(const MonthlyOnDay(1)).run()).getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });
  group('GetCycleSummary — paid for others (BR-25, D226)', () {
    // why: the README dinner: paid ₹2,400, ₹600 each for three others, so your part is ₹600.
    void addDinner(CalendarDate date) => ledger.entries.add(
          Entry(
            id: 200,
            amount: Money.fromMajor(600),
            kind: EntryKind.spent,
            categoryId: 1,
            date: date,
            createdAt: DateTime(date.year, date.month, date.day, 20),
            shares: <EntryShare>[
              for (int personId = 1; personId <= 3; personId++) EntryShare(personId: personId, amount: Money.fromMajor(600)),
            ],
          ),
        );

    void addNotLogged(int rupees, CalendarDate date) => ledger.entries.add(
          Entry(
            id: 300,
            amount: Money.fromMajor(rupees),
            kind: EntryKind.spent,
            categoryId: 1,
            date: date,
            createdAt: DateTime(date.year, date.month, date.day, 21),
            isNotLogged: true,
          ),
        );

    void addPayback(int rupees, CalendarDate date) => ledger.paidBack.add(PaidBack(date: date, amount: Money.fromMajor(rupees)));

    const CalendarDate yesterday = CalendarDate(2026, 10, 25);

    test('a dinner split three ways today: the hero is ₹630 (spec §4.2)', () async {
      addDinner(WorkedExample.today);
      final CycleSummary result = await summary();
      expect(result.pool, Money.fromMajor(14850));
      expect(result.todayShare, Money.fromMajor(1650));
      expect(result.spentToday, Money.fromMajor(1020));
      expect(result.safeToday, Money.fromMajor(630));
    });

    test('₹600 paid back today: the hero is ₹696 (spec §4.2)', () async {
      addDinner(WorkedExample.today);
      addPayback(600, WorkedExample.today);
      final CycleSummary result = await summary();
      expect(result.pool, Money.fromMajor(15450));
      expect(result.todayShare, Money.fromMajor(1716));
      expect(result.safeToday, Money.fromMajor(696));
    });

    test('E174: split yesterday, the pool is as if unsplit; only your part is in the pace', () async {
      ledger.entries.add(
        Entry(id: 200, amount: Money.fromMajor(2400), kind: EntryKind.spent, categoryId: 1, date: yesterday, createdAt: DateTime(2026, 10, 25, 20)),
      );
      final CycleSummary unsplit = await summary();
      ledger.entries.removeLast();
      addDinner(yesterday);
      final CycleSummary split = await summary();
      ledger.entries.removeLast();
      // why: ₹600 typed plus a ₹1,800 fix is the same pool with a pace ₹1,800 lower than unsplit (BR-7, BR-18).
      ledger.entries.add(
        Entry(id: 200, amount: Money.fromMajor(600), kind: EntryKind.spent, categoryId: 1, date: yesterday, createdAt: DateTime(2026, 10, 25, 20)),
      );
      addNotLogged(1800, yesterday);
      final CycleSummary paceLess1800 = await summary();

      expect(split.pool, unsplit.pool);
      expect(split.forecast, paceLess1800.forecast);
      expect(split.forecast, isNot(unsplit.forecast));
      expect(split, paceLess1800);
    });

    test('E177: a payback dated today is in G with no split entry in this cycle', () async {
      addPayback(600, WorkedExample.today);
      expect((await summary()).pool, Money.fromMajor(17250));
    });

    test('paybacks dated before the cycle start or after today are not in G', () async {
      addPayback(600, const CalendarDate(2026, 10, 3));
      addPayback(600, const CalendarDate(2026, 10, 27));
      expect((await summary()).pool, Money.fromMajor(16650));
    });

    test('a payback dated yesterday stays in the pool today', () async {
      addPayback(600, yesterday);
      expect((await summary()).pool, Money.fromMajor(17250));
    });

    test('a past week day rebuilt as it stood leaves out a payback dated after it', () async {
      setToday(const CalendarDate(2026, 10, 27));
      final List<WeekDay> before = (await summary()).week;
      addPayback(800, const CalendarDate(2026, 10, 27));
      final List<WeekDay> after = (await summary()).week;

      expect(after.first, before.first);
      expect(after.last.share - before.last.share, Money.fromMajor(100));
    });

    test('yesterday as it stood leaves out a payback dated today', () async {
      final Option<YesterdaySaving> before = (await summary()).savedYesterday;
      addPayback(600, WorkedExample.today);
      expect((await summary()).savedYesterday, before);
    });
  });

  group('GetCycleSummary — carried in (BR-26)', () {
    void carryFrom(CalendarDate start) =>
        settings.settings = BudgetSettings(paySwitches: settings.settings.paySwitches, carryStart: Option<CalendarDate>.of(start));

    // why: the design's September (BR-26 worked example): Got 45,000, typed Spent 39,600 and Saved 1,000 leave ₹4,400.
    void addSeptember() {
      addEntry(45000, const CalendarDate(2026, 9, 4), kind: EntryKind.got, recurringId: 1);
      addEntry(1000, const CalendarDate(2026, 9, 10), kind: EntryKind.saved);
      addEntry(39600, const CalendarDate(2026, 9, 15));
    }

    // why: only September and October's salary, so each cycle's balance reads plainly.
    void startOnOctoberPayday() {
      ledger.entries.clear();
      addSeptember();
      addEntry(45000, const CalendarDate(2026, 10, 4), kind: EntryKind.got, recurringId: 1);
      setToday(const CalendarDate(2026, 10, 4));
    }

    test('the design\'s worked example: September carries ₹4,400, about ₹142 more a day over 31 days', () async {
      startOnOctoberPayday();
      final CycleSummary unset = await summary();
      carryFrom(const CalendarDate(2026, 9, 4));
      final CycleSummary carried = await summary();

      expect(carried.cycle, const PayCycle(start: CalendarDate(2026, 10, 4), end: CalendarDate(2026, 11, 3)));
      expect(carried.carriedIn, Money.fromMajor(4400));
      expect(unset.pool, Money.fromMajor(43800));
      expect(unset.todayShare, Money.fromMajor(1412));
      expect(carried.pool, Money.fromMajor(48200));
      expect(carried.todayShare, Money.fromMajor(1554));
    });

    test('the design\'s worked example: September ₹3,100 short carries −₹3,100, about ₹100 less a day', () async {
      startOnOctoberPayday();
      addEntry(7500, const CalendarDate(2026, 9, 20));
      carryFrom(const CalendarDate(2026, 9, 4));
      final CycleSummary carried = await summary();

      expect(carried.carriedIn, Money.fromMajor(-3100));
      expect(carried.pool, Money.fromMajor(40700));
      expect(carried.todayShare, Money.fromMajor(1312));
    });

    test('the design\'s worked example: October ₹2,000 short runs on, so November carries ₹2,400', () async {
      startOnOctoberPayday();
      addEntry(47000, const CalendarDate(2026, 10, 20));
      carryFrom(const CalendarDate(2026, 9, 4));
      setToday(const CalendarDate(2026, 11, 4));
      final CycleSummary november = await summary();

      expect(november.cycle, const PayCycle(start: CalendarDate(2026, 11, 4), end: CalendarDate(2026, 12, 3)));
      expect(november.carriedIn, Money.fromMajor(2400));
    });

    test('carry start unset gives carriedIn zero', () async {
      startOnOctoberPayday();
      expect((await summary()).carriedIn, Money.zero);
    });

    test('carry start inside the current cycle gives zero', () async {
      startOnOctoberPayday();
      for (final CalendarDate start in const <CalendarDate>[CalendarDate(2026, 10, 4), CalendarDate(2026, 10, 10), CalendarDate(2026, 11, 4)]) {
        carryFrom(start);
        expect((await summary()).carriedIn, Money.zero, reason: '$start');
      }
    });

    test('a mid-cycle carry start in a fully tracked cycle counts from that cycle\'s start (E193, D242)', () async {
      startOnOctoberPayday();
      carryFrom(const CalendarDate(2026, 9, 10));
      expect((await summary()).carriedIn, Money.fromMajor(4400), reason: 'first saved 4 Sep, so it rounds down to 4 Sep: September carries');
      setToday(const CalendarDate(2026, 11, 4));
      expect((await summary()).carriedIn, Money.fromMajor(49400), reason: '4,400 + 45,000 over [4 Sep, 4 Nov)');
    });

    test('a payday change in the install cycle never carries the partly tracked bridge (E193, D241)', () async {
      // why: installed Tue 20 Oct in the cycle 4 Oct – 3 Nov, so Home pinned the next payday, 4 Nov.
      // Payday moved to the 15th on 25 Oct, so the bridge 4 Oct – 14 Nov is the install cycle.
      ledger.entries.clear();
      addEntry(45000, const CalendarDate(2026, 10, 4), kind: EntryKind.got, recurringId: 1, savedOn: const CalendarDate(2026, 10, 20));
      addEntry(10000, const CalendarDate(2026, 10, 22));
      addEntry(45000, const CalendarDate(2026, 11, 15), kind: EntryKind.got, recurringId: 1);
      addEntry(5000, const CalendarDate(2026, 11, 20));
      addEntry(1000, const CalendarDate(2026, 11, 25), kind: EntryKind.saved);
      recurring.rules = <RecurringRule>[
        WorkedExample.salary.copyWith(
          schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 11, 15)),
          nextDue: const CalendarDate(2026, 12, 15),
        ),
      ];
      settings.settings = BudgetSettings(
        paySwitches: const <PaySwitch>[PaySwitch(on: CalendarDate(2026, 10, 25), from: MonthlyOnDay(4))],
        carryStart: Option<CalendarDate>.of(const CalendarDate(2026, 11, 4)),
      );

      setToday(const CalendarDate(2026, 11, 15));
      final CycleSummary afterBridge = await summary();
      expect(afterBridge.cycle, const PayCycle(start: CalendarDate(2026, 11, 15), end: CalendarDate(2026, 12, 14)));
      expect(afterBridge.carriedIn, Money.zero, reason: 'the bridge is the install cycle: it never carries');

      setToday(const CalendarDate(2026, 12, 15));
      final CycleSummary december = await summary();
      expect(december.cycle, const PayCycle(start: CalendarDate(2026, 12, 15), end: CalendarDate(2027, 1, 14)));
      expect(december.carriedIn, Money.fromMajor(39000), reason: '45,000 − 5,000 − 1,000 over [15 Nov, 15 Dec)');
    });

    test('a payday moved earlier in the install cycle still carries the first fully tracked cycle (D242)', () async {
      // why: installed Tue 20 Oct in the cycle 4 Oct – 3 Nov, so Home pinned the next payday, 4 Nov,
      // and onboarding saved the back-posted salary that day. Payday moved to the 1st on 25 Oct: the
      // bridge 4 Oct – 31 Oct is the install cycle, and 1 Nov – 30 Nov, which holds 4 Nov, began after
      // the first entry was saved, so it is fully tracked and its shortfall carries.
      ledger.entries.clear();
      addEntry(45000, const CalendarDate(2026, 10, 4), kind: EntryKind.got, recurringId: 1, savedOn: const CalendarDate(2026, 10, 20));
      addEntry(10000, const CalendarDate(2026, 10, 22));
      addEntry(45000, const CalendarDate(2026, 11, 1), kind: EntryKind.got, recurringId: 1);
      addEntry(48000, const CalendarDate(2026, 11, 10));
      addEntry(1000, const CalendarDate(2026, 11, 20), kind: EntryKind.saved);
      addEntry(45000, const CalendarDate(2026, 12, 1), kind: EntryKind.got, recurringId: 1);
      recurring.rules = <RecurringRule>[
        WorkedExample.salary.copyWith(
          schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 11, 1)),
          nextDue: const CalendarDate(2027, 1, 1),
        ),
      ];
      settings.settings = BudgetSettings(
        paySwitches: const <PaySwitch>[PaySwitch(on: CalendarDate(2026, 10, 25), from: MonthlyOnDay(4))],
        carryStart: Option<CalendarDate>.of(const CalendarDate(2026, 11, 4)),
      );

      setToday(const CalendarDate(2026, 11, 1));
      final CycleSummary november = await summary();
      expect(november.cycle, const PayCycle(start: CalendarDate(2026, 11, 1), end: CalendarDate(2026, 11, 30)));
      expect(november.carriedIn, Money.zero, reason: 'the cycle that holds the carry start carries nothing in');

      setToday(const CalendarDate(2026, 12, 1));
      final CycleSummary december = await summary();
      expect(december.cycle, const PayCycle(start: CalendarDate(2026, 12, 1), end: CalendarDate(2026, 12, 31)));
      expect(december.carriedIn, const Money(-400000), reason: '45,000 − 48,000 − 1,000 over [1 Nov, 1 Dec)');
    });

    test('a weekly cycle carries every earlier week since the carry start (E192)', () async {
      // why: paid every Monday from 12 Oct; Mon 26 Oct's week carries in the two weeks before it.
      ledger.entries.clear();
      addEntry(10000, const CalendarDate(2026, 10, 12), kind: EntryKind.got, recurringId: 1);
      addEntry(3000, const CalendarDate(2026, 10, 14));
      addEntry(10000, const CalendarDate(2026, 10, 19), kind: EntryKind.got, recurringId: 1);
      addEntry(4000, const CalendarDate(2026, 10, 21));
      addEntry(500, const CalendarDate(2026, 10, 22), kind: EntryKind.saved);
      addEntry(1000, const CalendarDate(2026, 10, 26));
      recurring.rules = <RecurringRule>[
        WorkedExample.salary.copyWith(
          amount: Money.fromMajor(10000),
          schedule: const Schedule(frequency: Frequency.weekly, anchor: CalendarDate(2026, 10, 12)),
          nextDue: const CalendarDate(2026, 11, 2),
        ),
      ];
      carryFrom(const CalendarDate(2026, 10, 12));
      setToday(const CalendarDate(2026, 10, 26));

      final CycleSummary week = await summary();
      expect(week.cycle, const PayCycle(start: CalendarDate(2026, 10, 26), end: CalendarDate(2026, 11, 1)));
      expect(week.carriedIn, Money.fromMajor(12500), reason: '20,000 − 3,000 − 4,000 − 500 over [12 Oct, 26 Oct)');
    });

    test('a month-end cycle carries across a short February (E192)', () async {
      // why: paid on the last day of the month; 31 Jan – 27 Feb is the carry-start cycle, and
      // 28 Feb – 30 Mar carries in its balance. The 28 Feb salary is the next cycle's own.
      ledger.entries.clear();
      addEntry(40000, const CalendarDate(2027, 1, 31), kind: EntryKind.got, recurringId: 1);
      addEntry(25000, const CalendarDate(2027, 2, 10));
      addEntry(1000, const CalendarDate(2027, 2, 27));
      addEntry(40000, const CalendarDate(2027, 2, 28), kind: EntryKind.got, recurringId: 1);
      recurring.rules = <RecurringRule>[
        WorkedExample.salary.copyWith(
          amount: Money.fromMajor(40000),
          schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2027, 1, 31), lastDayOfMonth: true),
          nextDue: const CalendarDate(2027, 3, 31),
        ),
      ];
      carryFrom(const CalendarDate(2027, 1, 31));
      setToday(const CalendarDate(2027, 3, 1));

      final CycleSummary march = await summary();
      expect(march.cycle, const PayCycle(start: CalendarDate(2027, 2, 28), end: CalendarDate(2027, 3, 30)));
      expect(march.carriedIn, Money.fromMajor(14000), reason: '40,000 − 25,000 − 1,000 over [31 Jan, 28 Feb)');
    });

    test('a back-dated Spent into the previous cycle lowers today\'s share at once (E6)', () async {
      addSeptember();
      carryFrom(const CalendarDate(2026, 9, 4));
      expect((await summary()).todayShare, Money.fromMajor(2338));

      addEntry(1000, const CalendarDate(2026, 9, 1));
      expect((await summary()).todayShare, Money.fromMajor(2338), reason: 'before the carry start: in no CF');

      addEntry(3100, const CalendarDate(2026, 9, 20));
      final CycleSummary after = await summary();
      expect(after.carriedIn, Money.fromMajor(1300));
      expect(after.todayShare, Money.fromMajor(1994));
    });

    test('payday change bridge keeps CF; changing back restores it (E187, E48)', () async {
      addSeptember();
      carryFrom(const CalendarDate(2026, 9, 4));
      final CycleSummary before = await summary();
      expect(before.carriedIn, Money.fromMajor(4400));

      // why: BR-1a's example: payday on the 4th moved to the 25th on Mon 26 Oct.
      recurring.rules = <RecurringRule>[
        WorkedExample.salary.copyWith(
          schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 11, 25)),
          nextDue: const CalendarDate(2026, 11, 25),
        ),
        WorkedExample.rent,
        WorkedExample.electricity,
      ];
      settings.settings = BudgetSettings(
        paySwitches: const <PaySwitch>[PaySwitch(on: CalendarDate(2026, 10, 26), from: MonthlyOnDay(4))],
        carryStart: Option<CalendarDate>.of(const CalendarDate(2026, 9, 4)),
      );
      final CycleSummary bridged = await summary();
      expect(bridged.cycle, const PayCycle(start: CalendarDate(2026, 10, 4), end: CalendarDate(2026, 11, 24)));
      expect(bridged.carriedIn, Money.fromMajor(4400));

      recurring.rules = WorkedExample.rules;
      settings.settings = BudgetSettings(
        paySwitches: const <PaySwitch>[
          PaySwitch(on: CalendarDate(2026, 10, 26), from: MonthlyOnDay(4)),
          PaySwitch(on: CalendarDate(2026, 10, 26), from: MonthlyOnDay(25)),
        ],
        carryStart: Option<CalendarDate>.of(const CalendarDate(2026, 9, 4)),
      );
      final CycleSummary restored = await summary();
      expect(restored.carriedIn, Money.fromMajor(4400));
      expect(restored, before);
    });

    test('yesterday\'s note and week bars use the same carriedIn', () async {
      // why: a ₹3,100 carry. Sun 25 Oct as it stood: P = 3,100 + 16,650 = 19,750 over 10 days, A = 1,975.
      addEntry(3100, const CalendarDate(2026, 9, 10), kind: EntryKind.got);
      carryFrom(const CalendarDate(2026, 9, 4));
      final CycleSummary monday = await summary();

      expect(monday.carriedIn, Money.fromMajor(3100));
      expect(monday.todayShare, Money.fromMajor(2194));
      // why: nothing spent yesterday saves its whole 1,975 share, and today is exactly that much more a day.
      expect(
        monday.savedYesterday,
        Option<YesterdaySaving>.of(YesterdaySaving(saved: Money.fromMajor(1975), eachDayMore: Money.fromMajor(219))),
      );
      expect(monday.todayShare, Money.fromMajor(1975) + Money.fromMajor(219));

      setToday(const CalendarDate(2026, 10, 27));
      expect(
        (await summary()).week.first,
        WeekDay(date: WorkedExample.today, spent: Money.fromMajor(420), share: Money.fromMajor(2194)),
      );
    });

    test('an upgrader with past old-money fixes sees the same hero before and after the pin', () async {
      ledger.entries.clear();
      addEntry(250, const CalendarDate(2026, 7, 10));
      ledger.entries.add(
        Entry(
          id: 300,
          amount: Money.fromMajor(9000),
          kind: EntryKind.got,
          categoryId: 1,
          date: const CalendarDate(2026, 8, 20),
          createdAt: DateTime(2026, 8, 20, 21),
          isNotLogged: true,
        ),
      );
      addEntry(45000, const CalendarDate(2026, 9, 4), kind: EntryKind.got, recurringId: 1);
      addEntry(1200, const CalendarDate(2026, 9, 10));
      setToday(const CalendarDate(2026, 9, 15));

      final CycleSummary before = await summary();
      expect(before.cycle, const PayCycle(start: CalendarDate(2026, 9, 4), end: CalendarDate(2026, 10, 3)));
      expect((await PinCarryStart(ledger: ledger, settings: settings)(before.cycle).run()).isRight(), isTrue);
      expect(settings.settings.carryStart, const Option<CalendarDate>.of(CalendarDate(2026, 9, 4)));
      final CycleSummary after = await summary();

      expect(after.carriedIn, Money.zero);
      expect(after.pool, before.pool);
      expect(after.todayShare, before.todayShare);
    });
  });
}
