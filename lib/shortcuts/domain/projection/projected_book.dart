import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/pay_switch.dart';
import '../../../ledger/ledger.dart';

/// An in-memory copy of the ledger, paybacks, rules, skips and settings, on which the real
/// recurring engine and `GetCycleSummary` run for days still to come (widget spec §5).
///
/// The engine's posts land here, never in the database. Nothing else writes: the widget's rows
/// assume no new typed entries (FR-WG-5), so every write the app makes elsewhere is unsupported.
final class ProjectedBook {
  ProjectedBook({
    required List<Entry> entries,
    required List<RecurringRule> rules,
    required List<BillSkip> skips,
    required this.settings,
    required this.firstLogged,
    required List<PaidBack> paidBack,
    this._savingBaseline,
    this._carryBaseline = Money.zero,
  }) : _entries = <Entry>[...entries],
       _rules = <RecurringRule>[...rules],
       _skips = <BillSkip>[...skips],
       _paidBack = List<PaidBack>.unmodifiable(paidBack);

  final List<Entry> _entries;
  final List<PaidBack> _paidBack;
  final List<RecurringRule> _rules;
  final List<BillSkip> _skips;

  // why: the copy holds only a window of entries, so the real lifetime totals are the baseline and
  // only what the projection posts itself is added; without one, the copied entries are summed.
  final SavingTotals? _savingBaseline;

  // why: the copy holds entries and paybacks only from its window's start, so this is the ledger's
  // balance over `[carry start, window start)` (BR-26), read once when the copy is made; the copy's
  // own entries are counted on top. ₹0 when the carry start is unset or falls inside the window.
  final Money _carryBaseline;
  final List<Entry> _posted = <Entry>[];

  /// The settings as stored when the copy was made.
  final BudgetSettings settings;

  /// The ledger's first logged day when the copy was made.
  final Option<CalendarDate> firstLogged;

  /// The day the engine is running on; its posts are saved on it, as the database stamps a post
  /// with the time it was made.
  CalendarDate runningOn = CalendarDate(1970, 1, 1);

  /// The copy seen as a [LedgerRepository].
  late final LedgerRepository ledger = _ProjectedLedger(this);

  /// The copy seen as a [RecurringRepository].
  late final RecurringRepository recurring = _ProjectedRecurring(this);

  /// The copy seen as a [BudgetSettingsRepository].
  late final BudgetSettingsRepository budget = _ProjectedSettings(this);

  /// [day]'s *Spent* entries that no rule posted, oldest first, as Home's today's bar takes them.
  List<Entry> typedSpendsOn(CalendarDate day) =>
      _newestFirst(_entries.where((Entry e) => e.date == day)).reversed
          .where(
            (Entry e) =>
                e.kind == EntryKind.spent &&
                e.recurringId == null &&
                !e.isNotLogged,
          )
          .toList();

  Option<CalendarDate> _earliestSaved() => Option<CalendarDate>.fromNullable(
    _entries
        .map((Entry e) => CalendarDate.fromDateTime(e.createdAt))
        .fold<CalendarDate?>(
          null,
          (CalendarDate? first, CalendarDate day) =>
              first == null || day.isBefore(first) ? day : first,
        ),
  );

  List<Entry> _between(CalendarDate from, CalendarDate to) => _newestFirst(
    _entries.where((Entry e) => !e.date.isBefore(from) && !e.date.isAfter(to)),
  );

  // why: the same order as the database's read (date, then id, newest first), so every list built
  // from it comes out as Home's does.
  static List<Entry> _newestFirst(Iterable<Entry> entries) =>
      entries.toList()..sort(
        (Entry a, Entry b) =>
            a.date == b.date ? b.id.compareTo(a.id) : b.date.compareTo(a.date),
      );

  // why: as the database's post: an occurrence already posted or skipped for that rule and date is
  // left out, and each rule's next due date moves on.
  int _post(RecurringPosting posting) {
    int nextId = _entries.fold(
      0,
      (int top, Entry e) => e.id > top ? e.id : top,
    );
    int inserted = 0;
    for (final Occurrence occurrence in posting.occurrences) {
      if (_answered(occurrence)) {
        continue;
      }
      final RecurringRule rule = occurrence.rule;
      final Entry posted = Entry(
        id: ++nextId,
        amount: rule.amount,
        kind: rule.kind,
        categoryId: rule.categoryId,
        date: occurrence.date,
        createdAt: DateTime(runningOn.year, runningOn.month, runningOn.day),
        note: rule.kind == EntryKind.saved ? rule.label : null,
        recurringId: rule.id,
      );
      _entries.add(posted);
      _posted.add(posted);
      inserted++;
    }
    for (int i = 0; i < _rules.length; i++) {
      if (posting.nextDueByRuleId[_rules[i].id] case final CalendarDate next) {
        _rules[i] = _rules[i].copyWith(nextDue: next);
      }
    }
    return inserted;
  }

  SavingTotals _savingTotals() {
    final SavingTotals base = _savingBaseline ?? const SavingTotals();
    final List<Entry> counted = _savingBaseline == null ? _entries : _posted;
    Money sumOf(EntryKind kind, int id, int? Function(Entry) link) => counted
        .where((Entry e) => e.kind == kind && link(e) == id)
        .fold(Money.zero, (Money total, Entry e) => total + e.amount);
    final Set<int> ids = <int>{
      ...base.bySaving.keys,
      ...counted
          .where((Entry e) => e.kind == EntryKind.saved)
          .map((Entry e) => e.recurringId)
          .nonNulls,
      ...counted
          .where((Entry e) => e.kind == EntryKind.used)
          .map((Entry e) => e.savingId)
          .nonNulls,
    };
    return SavingTotals(
      bySaving: <int, ({Money putIn, Money used})>{
        for (final int id in ids)
          id: (
            putIn:
                (base.bySaving[id]?.putIn ?? Money.zero) +
                sumOf(EntryKind.saved, id, (Entry e) => e.recurringId),
            used:
                (base.bySaving[id]?.used ?? Money.zero) +
                sumOf(EntryKind.used, id, (Entry e) => e.savingId),
          ),
      },
      anyUse: base.anyUse || counted.any((Entry e) => e.kind == EntryKind.used),
    );
  }

  // why: `GetCycleSummary` always asks from the rounded carry start (the [_carryBaseline]'s start)
  // up to a cycle start in the window. Every copied entry and payback is dated on or after the
  // window's start, so counting the copy over `[from, before)` adds only what the baseline lacks:
  // the window's part, and any post the engine made here for an older day (a catch-up), which the
  // database didn't hold when the baseline was read. Counted as BR-18's `H` counts.
  Money _balanceBetween(CalendarDate from, CalendarDate before) {
    if (!before.isAfter(from)) {
      return Money.zero;
    }
    bool inRange(CalendarDate day) => !day.isBefore(from) && day.isBefore(before);
    final Money entries = _entries
        .where((Entry e) => inRange(e.date))
        .fold(_carryBaseline, _afterEntry);
    return _paidBack
        .where((PaidBack p) => inRange(p.date))
        .fold(entries, (Money held, PaidBack p) => held + p.amount);
  }

  static Money _afterEntry(Money held, Entry entry) => switch (entry.kind) {
    EntryKind.got => held + entry.amount,
    EntryKind.spent => held - entry.paid,
    EntryKind.saved => held - entry.amount,
    EntryKind.used || EntryKind.cardPaid => held,
  };

  bool _answered(Occurrence occurrence) {
    bool same(int? ruleId, CalendarDate date) =>
        ruleId == occurrence.rule.id && date == occurrence.date;
    return _entries.any((Entry e) => same(e.recurringId, e.date)) ||
        _skips.any((BillSkip s) => same(s.ruleId, s.date));
  }
}

/// [ProjectedBook]'s entries: reads only, apart from the engine's posts.
final class _ProjectedLedger implements LedgerRepository {
  const _ProjectedLedger(this._book);

  final ProjectedBook _book;

  @override
  TaskEither<Failure, List<Entry>> entriesBetween(
    CalendarDate from,
    CalendarDate to,
  ) => TaskEither<Failure, List<Entry>>.right(_book._between(from, to));

  // why: on an empty ledger the engine's first post is the first thing saved, as in the database.
  @override
  TaskEither<Failure, Option<CalendarDate>> firstLoggedOn() =>
      TaskEither<Failure, Option<CalendarDate>>.right(
        _book.firstLogged.alt(_book._earliestSaved),
      );

  @override
  TaskEither<Failure, Money> balanceBetween(CalendarDate from, CalendarDate before) =>
      TaskEither<Failure, Money>.right(_book._balanceBetween(from, before));

  @override
  Stream<void> get changes => const Stream<void>.empty();

  // why: only the split and Undo of *Won't pay* read one entry, and neither runs on a projected day.
  @override
  TaskEither<Failure, Entry> byId(int id) => throw _readOnly;

  @override
  TaskEither<Failure, Entry> add(EntryDraft draft) => throw _readOnly;

  @override
  TaskEither<Failure, Entry> addForRule(
    EntryDraft draft, {
    required int recurringId,
  }) => throw _readOnly;

  @override
  TaskEither<Failure, Entry> addForSaving(
    EntryDraft draft, {
    required int savingId,
  }) => throw _readOnly;

  @override
  TaskEither<Failure, Entry> replace(int id, EntryDraft draft) =>
      throw _readOnly;

  @override
  TaskEither<Failure, Entry> delete(int id) => throw _readOnly;

  @override
  TaskEither<Failure, Entry> restore(Entry entry) => throw _readOnly;

  @override
  TaskEither<Failure, Option<SavedTotal>> savedTotal() => throw _readOnly;

  @override
  TaskEither<Failure, bool> anyGot() => throw _readOnly;

  @override
  TaskEither<Failure, List<PaidBack>> paidBackBetween(
    CalendarDate from,
    CalendarDate to,
  ) => TaskEither<Failure, List<PaidBack>>.right(
    _book._paidBack
        .where((PaidBack p) => !p.date.isBefore(from) && !p.date.isAfter(to))
        .toList(),
  );

  // why: the engine stops a saving at its target from these totals, so a projected day must see the
  // puts-in it has already posted (SPEC BR-23, D213).
  @override
  TaskEither<Failure, SavingTotals> savingTotals() =>
      TaskEither<Failure, SavingTotals>.right(_book._savingTotals());
}

/// [ProjectedBook]'s rules and skips; [post] is the only write.
final class _ProjectedRecurring implements RecurringRepository {
  const _ProjectedRecurring(this._book);

  final ProjectedBook _book;

  @override
  TaskEither<Failure, List<RecurringRule>> activeRules() =>
      TaskEither<Failure, List<RecurringRule>>.right(
        List<RecurringRule>.unmodifiable(_book._rules),
      );

  @override
  TaskEither<Failure, int> post(RecurringPosting posting) =>
      TaskEither<Failure, int>(
        () async => Either<Failure, int>.right(_book._post(posting)),
      );

  @override
  TaskEither<Failure, List<BillSkip>> skipsBetween(
    CalendarDate from,
    CalendarDate to,
  ) => TaskEither<Failure, List<BillSkip>>.right(
    _book._skips
        .where((BillSkip s) => !s.date.isBefore(from) && !s.date.isAfter(to))
        .toList(),
  );

  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  TaskEither<Failure, Unit> startFresh(LedgerSetup setup) => throw _readOnly;

  @override
  TaskEither<Failure, RecurringRule> add(RecurringDraft draft) =>
      throw _readOnly;

  @override
  TaskEither<Failure, RecurringRule> update(RecurringRule rule) =>
      throw _readOnly;

  @override
  TaskEither<Failure, Unit> markTargetReached(
    int id,
    Money target,
    CalendarDate on,
  ) => throw _readOnly;

  @override
  TaskEither<Failure, Unit> setActive(int id, {required bool active}) =>
      throw _readOnly;

  @override
  TaskEither<Failure, Unit> removeWithPostedEntries(int id, {required CalendarDate since}) =>
      throw _readOnly;

  @override
  TaskEither<Failure, Unit> skip(BillSkip skip) => throw _readOnly;

  @override
  TaskEither<Failure, Unit> unskip(BillSkip skip) => throw _readOnly;
}

/// [ProjectedBook]'s settings, as stored.
final class _ProjectedSettings implements BudgetSettingsRepository {
  const _ProjectedSettings(this._book);

  final ProjectedBook _book;

  @override
  TaskEither<Failure, BudgetSettings> read() =>
      TaskEither<Failure, BudgetSettings>.right(_book.settings);

  @override
  TaskEither<Failure, Unit> addPaySwitch(PaySwitch change) => throw _readOnly;

  @override
  TaskEither<Failure, Unit> pinCarryStart(CalendarDate start) => throw _readOnly;

  // why: the install line is a Home line; no projected day reads it, and it can't be written here.
  @override
  TaskEither<Failure, bool> installLineSeen() =>
      TaskEither<Failure, bool>.right(true);

  @override
  TaskEither<Failure, Unit> markInstallLineSeen() => throw _readOnly;
}

// why: only the engine and the summary run on the copy; any other write is a programming error,
// and a projected row must never pretend a user's change happened.
final UnsupportedError _readOnly = UnsupportedError(
  'A projected ledger only takes the engine\'s posts.',
);
