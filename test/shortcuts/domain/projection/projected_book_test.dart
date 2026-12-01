import 'package:hisaab/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/pay_rule.dart';
import 'package:hisaab/core/time/pay_switch.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/shortcuts/domain/projection/projected_book.dart';

import '../../../helpers/fixtures/ledger/worked_example.dart';

void main() {
  late ProjectedBook book;

  setUp(() {
    book = ProjectedBook(
      entries: WorkedExample.entries,
      rules: WorkedExample.rules,
      skips: <BillSkip>[BillSkip(ruleId: WorkedExample.electricity.id, date: const CalendarDate(2026, 10, 29))],
      settings: const BudgetSettings(),
      firstLogged: const Option<CalendarDate>.of(CalendarDate(2026, 10, 4)),
      paidBack: const <PaidBack>[],
    );
  });

  T right<T>(Either<Failure, T> result) => result.getOrElse((Failure f) => fail(f.message));

  group('ProjectedBook', () {
    test("reads entries newest first by date, then id, as the database does", () async {
      final List<Entry> read = right(await book.ledger.entriesBetween(const CalendarDate(2026, 10, 20), WorkedExample.today).run());
      expect(read.map((Entry e) => e.id), <int>[6, 5, 4, 3]);
    });

    test("today's typed spends come oldest first, without bills", () {
      expect(book.typedSpendsOn(WorkedExample.today).map((Entry e) => e.id), <int>[4, 5, 6]);
      expect(book.typedSpendsOn(const CalendarDate(2026, 10, 5)), isEmpty);
    });

    test('a post adds the entries, skips a skipped or posted day, and moves the next due', () async {
      book.runningOn = const CalendarDate(2026, 11, 5);
      final RecurringRule rent = WorkedExample.rent;
      final RecurringRule electricity = WorkedExample.electricity;
      final int posted = right(
        await book.recurring
            .post(RecurringPosting(
              occurrences: <Occurrence>[
                Occurrence(rule: rent, date: const CalendarDate(2026, 11, 5)),
                Occurrence(rule: rent, date: const CalendarDate(2026, 10, 5)),
                Occurrence(rule: electricity, date: const CalendarDate(2026, 10, 29)),
              ],
              nextDueByRuleId: <int, CalendarDate>{rent.id: const CalendarDate(2026, 12, 5)},
            ))
            .run(),
      );

      expect(posted, 1);
      final Entry entry = right(await book.ledger.entriesBetween(const CalendarDate(2026, 11, 5), const CalendarDate(2026, 11, 5)).run()).single;
      expect((entry.id, entry.recurringId, entry.amount, entry.note, entry.createdAt), (7, rent.id, rent.amount, null, DateTime(2026, 11, 5)));
      final List<RecurringRule> rules = right(await book.recurring.activeRules().run());
      expect(rules.map((RecurringRule r) => r.nextDue), <CalendarDate>[WorkedExample.salary.nextDue, const CalendarDate(2026, 12, 5), electricity.nextDue]);
    });

    test("a posted saving carries its rule's name, as the database's post does (D120)", () async {
      final ProjectedBook savings = ProjectedBook(
        entries: const <Entry>[],
        rules: <RecurringRule>[WorkedExample.rd],
        skips: const <BillSkip>[],
        settings: const BudgetSettings(),
        firstLogged: const Option<CalendarDate>.none(),
        paidBack: const <PaidBack>[],
      )..runningOn = const CalendarDate(2026, 11, 10);
      right(await savings.recurring
          .post(RecurringPosting(occurrences: <Occurrence>[Occurrence(rule: WorkedExample.rd, date: const CalendarDate(2026, 11, 10))], nextDueByRuleId: const <int, CalendarDate>{}))
          .run());

      final List<Entry> read = right(await savings.ledger.entriesBetween(const CalendarDate(2026, 11, 10), const CalendarDate(2026, 11, 10)).run());
      expect(read.single.note, 'RD');
    });

    test('the first logged day is the stored one, or the first post on an empty ledger', () async {
      expect(right(await book.ledger.firstLoggedOn().run()), const Option<CalendarDate>.of(CalendarDate(2026, 10, 4)));
      final ProjectedBook empty = ProjectedBook(
        entries: const <Entry>[],
        rules: <RecurringRule>[WorkedExample.salary],
        skips: const <BillSkip>[],
        settings: const BudgetSettings(),
        firstLogged: const Option<CalendarDate>.none(),
        paidBack: const <PaidBack>[],
      );
      expect(right(await empty.ledger.firstLoggedOn().run()), const Option<CalendarDate>.none());
      empty.runningOn = const CalendarDate(2026, 11, 4);
      right(await empty.recurring
          .post(RecurringPosting(occurrences: <Occurrence>[Occurrence(rule: WorkedExample.salary, date: const CalendarDate(2026, 11, 4))], nextDueByRuleId: const <int, CalendarDate>{}))
          .run());
      expect(right(await empty.ledger.firstLoggedOn().run()), const Option<CalendarDate>.of(CalendarDate(2026, 11, 4)));
    });

    test('reads skips in range and the stored settings', () async {
      expect(right(await book.recurring.skipsBetween(const CalendarDate(2026, 10, 1), const CalendarDate(2026, 10, 28)).run()), isEmpty);
      expect(right(await book.recurring.skipsBetween(const CalendarDate(2026, 10, 29), const CalendarDate(2026, 10, 29)).run()), hasLength(1));
      expect(right(await book.budget.read().run()), const BudgetSettings());
    });

    test('reads the paybacks dated in range, and none when it was given none', () async {
      final ProjectedBook withPaybacks = ProjectedBook(
        entries: WorkedExample.entries,
        rules: WorkedExample.rules,
        skips: const <BillSkip>[],
        settings: const BudgetSettings(),
        firstLogged: const Option<CalendarDate>.none(),
        paidBack: <PaidBack>[
          PaidBack(date: const CalendarDate(2026, 10, 3), amount: Money.fromMajor(100)),
          PaidBack(date: const CalendarDate(2026, 10, 4), amount: Money.fromMajor(200)),
          PaidBack(date: WorkedExample.today, amount: Money.fromMajor(300)),
          PaidBack(date: const CalendarDate(2026, 10, 27), amount: Money.fromMajor(400)),
        ],
      );

      final List<PaidBack> read = right(await withPaybacks.ledger.paidBackBetween(const CalendarDate(2026, 10, 4), WorkedExample.today).run());

      expect(read.map((PaidBack p) => p.amount), <Money>[Money.fromMajor(200), Money.fromMajor(300)]);
      expect(right(await book.ledger.paidBackBetween(const CalendarDate(2026, 10, 4), WorkedExample.today).run()), isEmpty);
    });

    test('never changes on its own', () async {
      expect(book.ledger.changes, emitsDone);
      expect(book.recurring.changes, emitsDone);
    });

    test('takes no write but the engine\'s posts', () {
      final EntryDraft draft = WorkedExample.entries.first.draft;
      final List<void Function()> writes = <void Function()>[
        () => book.ledger.add(draft),
        () => book.ledger.addForRule(draft, recurringId: 1),
        () => book.ledger.replace(1, draft),
        () => book.ledger.delete(1),
        () => book.ledger.restore(WorkedExample.entries.first),
        () => book.ledger.savedTotal(),
        () => book.recurring.startFresh(const LedgerSetup(rules: <RecurringDraft>[])),
        () => book.recurring.add(WorkedExample.rent.draft),
        () => book.recurring.update(WorkedExample.rent),
        () => book.recurring.setActive(1, active: false),
        () => book.recurring.skip(BillSkip(ruleId: 1, date: WorkedExample.today)),
        () => book.recurring.unskip(BillSkip(ruleId: 1, date: WorkedExample.today)),
        () => book.budget.addPaySwitch(PaySwitch(on: WorkedExample.today, from: const MonthlyOnDay(4))),
      ];
      for (final void Function() write in writes) {
        expect(write, throwsUnsupportedError);
      }
    });
  });
  test('typedSpendsOn ignores a used entry (FR-WG-3, BR-19)', () {
    final ProjectedBook withUsed = ProjectedBook(
      entries: <Entry>[
        ...WorkedExample.entries,
        Entry(
          id: 90,
          amount: Money.fromMajor(4000),
          kind: EntryKind.used,
          categoryId: 11,
          date: WorkedExample.today,
          createdAt: WorkedExample.now,
          note: 'Insurance',
          savingId: 5,
        ),
      ],
      rules: WorkedExample.rules,
      skips: const <BillSkip>[],
      settings: const BudgetSettings(),
      firstLogged: const Option<CalendarDate>.of(CalendarDate(2026, 10, 4)),
      paidBack: const <PaidBack>[],
    );

    expect(withUsed.typedSpendsOn(WorkedExample.today).map((Entry e) => e.id), <int>[4, 5, 6]);
  });

  test('a projected ledger reads no single entry by id: nothing on a projected day needs one', () {
    expect(() => book.ledger.byId(1), throwsUnsupportedError);
  });

  test('a projected ledger refuses the Used writes, as it refuses every other', () {
    expect(
      () => book.ledger.addForSaving(
        EntryDraft(amount: Money.fromMajor(1), kind: EntryKind.used, categoryId: 11, date: WorkedExample.today),
        savingId: 5,
      ),
      throwsUnsupportedError,
    );
  });

  test('a projected ledger reports the put-in and use of each saving from its entries (BR-23)', () async {
    Entry entry(int id, EntryKind kind, int rupees, {int? recurringId, int? savingId}) => Entry(
          id: id,
          amount: Money.fromMajor(rupees),
          kind: kind,
          categoryId: 11,
          date: const CalendarDate(2026, 10, 1),
          createdAt: DateTime(2026, 10, 1),
          recurringId: recurringId,
          savingId: savingId,
        );
    final ProjectedBook saved = ProjectedBook(
      entries: <Entry>[
        entry(1, EntryKind.saved, 5000, recurringId: 5),
        entry(2, EntryKind.saved, 3000, recurringId: 5),
        entry(3, EntryKind.used, 2000, savingId: 5),
      ],
      rules: const <RecurringRule>[],
      skips: const <BillSkip>[],
      settings: const BudgetSettings(),
      firstLogged: const Option<CalendarDate>.none(),
      paidBack: const <PaidBack>[],
    );

    final SavingTotals totals = right(await saved.ledger.savingTotals().run());

    expect(totals.bySaving, <int, ({Money putIn, Money used})>{5: (putIn: Money.fromMajor(8000), used: Money.fromMajor(2000))});
    expect(totals.anyUse, isTrue);
  });

  group('a projected ledger\'s balance (BR-26, FR-WG-5)', () {
    Entry entry(int id, EntryKind kind, int rupees, CalendarDate date, {List<EntryShare> shares = const <EntryShare>[]}) => Entry(
          id: id,
          amount: Money.fromMajor(rupees),
          kind: kind,
          categoryId: 11,
          date: date,
          createdAt: DateTime(2026, 10, 1),
          shares: shares,
        );
    // why: a copy whose window starts on 1 Oct, carrying ₹20,000 from before it.
    ProjectedBook carried() => ProjectedBook(
          entries: <Entry>[
            entry(1, EntryKind.got, 45000, const CalendarDate(2026, 10, 4)),
            entry(2, EntryKind.spent, 1000, const CalendarDate(2026, 10, 6),
                shares: <EntryShare>[EntryShare(personId: 1, amount: Money.fromMajor(500))]),
            entry(3, EntryKind.saved, 5000, const CalendarDate(2026, 10, 10)),
            entry(4, EntryKind.used, 2000, const CalendarDate(2026, 10, 12)),
            entry(5, EntryKind.cardPaid, 9000, const CalendarDate(2026, 10, 30)),
            entry(6, EntryKind.spent, 300, const CalendarDate(2026, 11, 4)),
          ],
          rules: <RecurringRule>[WorkedExample.salary],
          skips: const <BillSkip>[],
          settings: const BudgetSettings(),
          firstLogged: const Option<CalendarDate>.none(),
          paidBack: <PaidBack>[
            PaidBack(date: const CalendarDate(2026, 10, 20), amount: Money.fromMajor(600)),
            PaidBack(date: const CalendarDate(2026, 11, 4), amount: Money.fromMajor(700)),
          ],
          carryBaseline: Money.fromMajor(20000),
        );

    Future<Money> balance(ProjectedBook book, CalendarDate from, CalendarDate before) async =>
        right(await book.ledger.balanceBetween(from, before).run());

    test('is the baseline plus the window, counted as H counts, up to the day before', () async {
      // why: 20,000 + 45,000 − 1,500 paid − 5,000 saved + 600 back; Used and the card bill count
      // nothing, and 4 Nov is the end, so its spend and payback are left out.
      expect(await balance(carried(), const CalendarDate(2026, 8, 4), const CalendarDate(2026, 11, 4)), Money.fromMajor(59100));
    });

    test('is the baseline alone up to the window\'s start', () async {
      expect(await balance(carried(), const CalendarDate(2026, 8, 4), const CalendarDate(2026, 10, 1)), Money.fromMajor(20000));
    });

    test('is ₹0 when the range is empty', () async {
      expect(await balance(carried(), const CalendarDate(2026, 11, 4), const CalendarDate(2026, 11, 4)), Money.zero);
      expect(await balance(carried(), const CalendarDate(2026, 11, 4), const CalendarDate(2026, 10, 4)), Money.zero);
    });

    test('with no baseline, a carry start inside the window counts only the copy from it', () async {
      final ProjectedBook inside = ProjectedBook(
        entries: <Entry>[
          entry(1, EntryKind.got, 45000, const CalendarDate(2026, 10, 4)),
          entry(2, EntryKind.spent, 400, const CalendarDate(2026, 10, 3)),
        ],
        rules: const <RecurringRule>[],
        skips: const <BillSkip>[],
        settings: const BudgetSettings(),
        firstLogged: const Option<CalendarDate>.none(),
        paidBack: const <PaidBack>[],
      );

      expect(await balance(inside, const CalendarDate(2026, 10, 4), const CalendarDate(2026, 11, 4)), Money.fromMajor(45000));
    });

    test('counts an engine post dated before the window, which the baseline never saw', () async {
      final ProjectedBook book = carried()..runningOn = const CalendarDate(2026, 10, 26);
      right(await book.recurring
          .post(RecurringPosting(
            occurrences: <Occurrence>[Occurrence(rule: WorkedExample.salary, date: const CalendarDate(2026, 9, 4))],
            nextDueByRuleId: const <int, CalendarDate>{},
          ))
          .run());

      expect(await balance(book, const CalendarDate(2026, 8, 4), const CalendarDate(2026, 10, 1)),
          Money.fromMajor(20000) + WorkedExample.salary.amount);
    });
  });
}
