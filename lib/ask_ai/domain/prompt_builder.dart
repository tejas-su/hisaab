import 'package:fpdart/fpdart.dart';

import '../../core/money/money.dart';
import '../../core/money/money_formatter.dart';
import '../../core/time/calendar_date.dart';
import '../../core/time/pay_cycle.dart';
import '../../core/time/pay_rule.dart';
import '../../ledger/ledger.dart';
import 'ask_goal.dart';
import 'entities/prompt_choice.dart';
import 'entities/prompt_input.dart';
import 'entities/prompt_text.dart';
import 'prompt_csv.dart';

/// Turns the ledger into the Ask AI prompt (SPEC BR-15): role, context, the app's own numbers
/// when the period holds today, summary, bills, entries as CSV, then the task.
///
/// The text is English whatever the app language, since it is written for the AI, and it is
/// byte-identical for the same input (DECISIONS D59).
abstract final class PromptBuilder {
  static const String _savingsCategory = 'savings';
  static const String _cardBillCategory = 'card bill';
  static const String _cardBillKind = 'card_bill_paid';

  /// Follows the explaining lines when any card line carries a check (BR-15, D253).
  static const String _cardClause =
      'A credit card line\'s "paid in full" counts bills the user paid completely, not just the minimum, and "on time" counts bills '
      'paid by their due day. The limit use is the last bill paid in full divided by the card\'s limit. These come from the user\'s '
      'own answers in the app. Use them for credit card advice, such as interest and credit score habits. Do not count card bill '
      'payments as spending.';
  static const String _notLoggedCategory = 'not logged';

  // why: the AI would otherwise read a fix as a purchase or a habit, but it is the difference found
  // when the user checked their real money, so it is a one-off correction (BR-15, BR-18, D188).
  static const String _notLoggedClause =
      'Entries with the category "not logged" are corrections. When the user checked their real money it differed '
      'from this list, so one entry was added for the difference. Treat each as a one-off, not as a purchase or a habit, '
      'and do not give spending advice about it.';

  // why: the AI would otherwise add a *Used* entry to spending, but the money was counted when it
  // was put in, so it is not spending and moves no number (BR-15, BR-19, D188).
  static const String _usedClause =
      'Entries of kind "used" are costs the user paid from money they had already set aside in a saving, '
      'such as a yearly insurance bill. That money was counted when it was put in, so it is not spending '
      'in this period and does not change the daily number. Do not add it to spending.';

  // why: the AI would otherwise read a target as a spending limit, or suggest cutting a saving the user
  // is already saving up for; a saving stops at its target, so the date is only an estimate (BR-15, BR-23, D215).
  static const String _targetClause =
      'A saving with a target is something the user chose to save up to. The date is an estimate at the current monthly amount, '
      'and a saving with a target stops putting in when it reaches the target. Treat the target as a goal, not as spending.';

  /// The longest text before the oldest entries are grouped by week.
  static const int maxLength = 12000;

  static final MoneyFormatter _money = MoneyFormatter();

  static const String _role =
      'You are a friendly money coach for someone in India. Reply in simple English, under 200 words.\n'
      'Use only the numbers below. Write amounts in ₹ with Indian grouping (₹1,25,000).\n'
      "If there is too little data to judge, say so. Don't name specific stocks, funds, loans or apps.";

  static const List<String> _weekdays = <String>['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  /// Builds the prompt for [choice] from [input]; [nameOf] gives each category's shown name.
  ///
  /// When the text would pass [maxLength], the oldest weeks are grouped one at a time until it
  /// fits, or until every week is grouped.
  static PromptText build(PromptInput input, PromptChoice choice, {required String Function(Category) nameOf}) {
    final List<PayCycle> cycles = input.cycles.take(choice.period.cycleCount).toList();
    final PayCycle period = PayCycle(start: cycles.last.start, end: cycles.first.end);
    final List<Entry> entries = _entriesIn(input, period);
    final _Names names = _Names(input.categories, nameOf);
    final _Draft draft = _Draft(
      head: <String>[
        _role,
        _context(input, period),
        ..._facts(input),
        ..._targetLines(input),
        if (entries.any((Entry e) => e.isNotLogged)) _notLoggedClause,
        if (entries.any((Entry e) => e.kind == EntryKind.used)) _usedClause,
        if (_hasCardCheck(input)) _cardClause,
        _summary(entries, names),
        _bills(input.bills, input.cardChecks),
        '',
      ].join('\n'),
      entries: entries,
      weeks: _weeks(period),
      names: names,
      choice: choice,
      task: _task(input, choice),
    );
    return Iterable<int>.generate(draft.weeks.length)
        .map(draft.grouping)
        .firstWhere((PromptText prompt) => prompt.text.length <= maxLength, orElse: () => draft.grouping(draft.weeks.length));
  }

  /// The period's entries up to today, oldest first.
  static List<Entry> _entriesIn(PromptInput input, PayCycle period) =>
      input.entries.where((Entry e) => period.contains(e.date) && !e.date.isAfter(input.today)).toList()
        ..sort((Entry a, Entry b) => a.date == b.date ? a.id.compareTo(b.id) : a.date.compareTo(b.date));

  // why: blocks from the period start, not calendar weeks, so the first block never straddles
  // the period's start and every grouped line covers whole days of the period (DECISIONS D64).
  static List<PayCycle> _weeks(PayCycle period) => Iterable<int>.generate((period.lengthInDays + 6) ~/ 7).map((int week) {
    final CalendarDate from = period.start.addDays(week * 7);
    final CalendarDate to = from.addDays(6);
    return PayCycle(start: from, end: to.isAfter(period.end) ? period.end : to);
  }).toList();

  static String _context(PromptInput input, PayCycle period) {
    final String income = input.incomeRule.match(
      () => 'varies',
      (RecurringRule rule) =>
          '${_money.format(rule.amount)}/${_per(rule.schedule.frequency)} (${_payday(input.payRule)})',
    );
    return 'Context: income $income, currency ${Money.zero.currency.code}, period ${period.start.toIso()}..${period.end.toIso()}, '
        'today ${input.today.toIso()}${_carried(input)}.';
  }

  // why: Home's number includes the balance carried in (BR-26), so the AI is told it, or its
  // sums from this period's entries alone would not match. Only a summary of today carries it.
  static String _carried(PromptInput input) => input.summary
      .map((CycleSummary summary) => summary.carriedIn)
      .filter((Money carried) => !carried.isZero)
      .match(
        () => '',
        (Money carried) => ', carried in ${carried.isNegative ? '' : '+'}${_money.format(carried)} from earlier periods',
      );

  // why: the AI is told Home's own numbers as fact, so its answer can't contradict the hero
  // (SPEC BR-15). Home shows no hero without income, so neither does the prompt.
  static List<String> _facts(PromptInput input) => input.summary
      .filter((CycleSummary summary) => summary.state is! NoIncome)
      .match(
        () => const <String>[],
        (CycleSummary summary) => <String>[
          'From my app, and correct: ${<String>[
            'safe to spend today ${_money.format(_safeToday(summary))}',
            ..._forecast(summary),
            ..._savings(_stillPuttingIn(input)),
          ].join('; ')}.',
        ],
      );

  // why: as on Home's hero, an overspent day reads ₹0, never a negative amount.
  static Money _safeToday(CycleSummary summary) => switch (summary.state) {
    OverToday() || OverCycle() => Money.zero,
    NoIncome() || SlowDown() || OnTrack() => summary.safeToday.isNegative ? Money.zero : summary.safeToday,
  };

  // why: a calendar-month cycle has no payday, so it lasts till month end, as Home's range line says (D117).
  static List<String> _forecast(CycleSummary summary) => switch (summary.forecast) {
    LastsTillPayday(:final Money spare) => <String>[
      'at this pace it lasts till ${summary.endsAtMonthEnd ? 'month end' : 'payday'} with about ${_money.format(spare)} spare',
    ],
    RunsOut(:final CalendarDate date) => <String>['at this pace it runs out on ${date.toIso()}'],
    TooEarlyToForecast() => const <String>[],
  };

  // why: the AI is told what goes into savings each month, so it never suggests cutting it as
  // spending (D120). Soonest first, as the Savings list orders them.
  static List<String> _savings(List<RecurringRule> savings) {
    if (savings.isEmpty) {
      return const <String>[];
    }
    final List<RecurringRule> soonest = <RecurringRule>[...savings]
      ..sort((RecurringRule a, RecurringRule b) => a.nextDue.compareTo(b.nextDue));
    final Money total = soonest.fold(Money.zero, (Money sum, RecurringRule r) => sum + r.amount);
    final String each = soonest.map((RecurringRule r) => '${r.label} on the ${_ordinal(r.schedule.anchor.day)}').join(', ');
    return <String>['I save ${_money.format(total)} a month ($each)'];
  }

  // why: a saving that has reached its target posts nothing, so it is left out of the monthly total
  // the AI is told; it is named in its own "reached" sentence instead (BR-15, BR-23, D215).
  static List<RecurringRule> _stillPuttingIn(PromptInput input) =>
      input.savings.where((RecurringRule r) => _progress(input, r) is! TargetReached).toList();

  // why: the numbers come from SavingTarget, as the Savings list's do, never recomputed here (BR-15, D79, D215).
  static TargetProgress? _progress(PromptInput input, RecurringRule saving) => saving.target.match(
    () => null,
    (Money target) => SavingTarget.progress(
      target: target,
      setAside: input.setAsideBySaving[saving.id] ?? Money.zero,
      saving: saving,
    ),
  );

  // why: first person like the savings clause, one line after the facts, and the explaining line only
  // when a target exists, so every other export stays byte-identical (BR-15, D188, D215). Without a
  // facts line (no income) there is nothing to attach them to.
  static List<String> _targetLines(PromptInput input) {
    final bool hasFacts = input.summary.filter((CycleSummary s) => s.state is! NoIncome).isSome();
    final List<RecurringRule> withTarget = (input.savings.where((RecurringRule r) => r.target.isSome()).toList()
      ..sort((RecurringRule a, RecurringRule b) => a.nextDue.compareTo(b.nextDue)));
    if (!hasFacts || withTarget.isEmpty) {
      return const <String>[];
    }
    return <String>[withTarget.map((RecurringRule r) => _targetSentence(input, r)).join(' '), _targetClause];
  }

  static String _targetSentence(PromptInput input, RecurringRule saving) {
    final Money target = saving.target.match(() => Money.zero, (Money t) => t);
    final Money setAside = input.setAsideBySaving[saving.id] ?? Money.zero;
    final String held = setAside.isZero ? 'nothing set aside yet' : '${_money.format(setAside)} set aside';
    final String each = '${_money.format(saving.amount)} a month';
    return switch (_progress(input, saving)) {
      TargetReached() =>
        'My ${saving.label} saving has reached its target of ${_money.format(target)}, with ${_money.format(setAside)} set aside. '
            'It puts in nothing more.',
      TargetEstimate(:final CalendarDate doneOn) =>
        'My ${saving.label} saving has a target of ${_money.format(target)} and $held. '
            'At $each it would reach the target around ${doneOn.toIso()}.',
      _ => 'My ${saving.label} saving has a target of ${_money.format(target)} and $held. '
          'At $each it is more than ${SavingTarget.maxPutIns ~/ 12} years from the target.',
    };
  }

  static String _per(Frequency frequency) => switch (frequency) {
    Frequency.weekly => 'week',
    Frequency.biweekly => '2 weeks',
    Frequency.monthly => 'month',
    Frequency.yearly => 'year',
  };

  static String _payday(PayRule rule) => switch (rule) {
    MonthlyOnDay(:final int day) => 'payday ${_ordinal(day)}',
    LastDayOfMonth() => 'payday last day of the month',
    WeeklyOn(:final int weekday) => 'paid every ${_weekdays[weekday - 1]}',
    IrregularIncome() => 'no fixed payday',
  };

  static String _ordinal(int day) {
    final String suffix = day >= 11 && day <= 13
        ? 'th'
        : switch (day % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return '$day$suffix';
  }

  static String _summary(List<Entry> entries, _Names names) {
    final Map<int, Money> spentBy = entries
        .where((Entry e) => e.kind == EntryKind.spent && !e.isNotLogged)
        .fold(
          <int, Money>{},
          (Map<int, Money> totals, Entry e) => <int, Money>{...totals, e.categoryId: (totals[e.categoryId] ?? Money.zero) + e.amount},
        );
    final List<String> rows =
        (spentBy.entries.toList()..sort(
              (MapEntry<int, Money> a, MapEntry<int, Money> b) =>
                  a.value == b.value ? names.of(a.key).sort.compareTo(names.of(b.key).sort) : b.value.compareTo(a.value),
            ))
            .map((MapEntry<int, Money> row) => '${names.nameOf(row.key)} ${_money.digits(row.value)}${_limit(names.of(row.key))}')
            .toList();
    return 'Spent ${_money.format(_sum(entries, EntryKind.spent))}, got ${_money.format(_sum(entries, EntryKind.got))}. '
        'By category: ${rows.isEmpty ? 'none' : rows.join('; ')}.';
  }

  static String _limit(Category category) => category.limit.match(() => '', (Money l) => ' (limit ${_money.digits(l)} a pay cycle)');

  static String _bills(List<RecurringRule> bills, Map<int, CardCheck> checks) {
    final List<String> rows =
        (bills.toList()
              ..sort((RecurringRule a, RecurringRule b) => a.nextDue == b.nextDue ? a.id.compareTo(b.id) : a.nextDue.compareTo(b.nextDue)))
            .map(
              (RecurringRule bill) => switch (bill.amountMode) {
                AmountMode.fixed => bill.schedule.frequency == Frequency.monthly
                    ? '${bill.label} ${_money.digits(bill.amount)} monthly on day ${bill.schedule.anchor.day}'
                    : '${bill.label} ${_money.digits(bill.amount)} ${bill.schedule.frequency.name}',
                // why: the amount is only last time's, and the AI must not count a card bill on
                // top of the card buys already in the entries (D123).
                AmountMode.varies =>
                  '${bill.label} monthly on day ${bill.schedule.anchor.day} (changes, about ${_money.digits(bill.amount)})',
                AmountMode.card =>
                  '${bill.label} ${_money.digits(bill.amount)} monthly on day ${bill.schedule.anchor.day} '
                  '(credit card; purchases already listed${_cardFacts(bill, Option<CardCheck>.fromNullable(checks[bill.id]))})',
              },
            )
            .toList();
    return 'Recurring bills: ${rows.isEmpty ? 'none' : rows.join('; ')}.';
  }

  static bool _hasCardCheck(PromptInput input) =>
      input.bills.any((RecurringRule bill) => bill.amountMode == AmountMode.card && input.cardChecks.containsKey(bill.id));

  // why: each fact only when present, so a card with none reads exactly as before (D253).
  static String _cardFacts(RecurringRule card, Option<CardCheck> check) => <String>[
        card.cardLimit.match(() => '', (Money limit) => '; limit ${_money.digits(limit)}'),
        card.cardInterest.match(() => '', (CardInterest rate) => '; interest ${rate.percentText} a month'),
        check.match(() => '', _cardCounts),
        check.flatMap((CardCheck c) => c.limitUsedPercent).match(() => '', (int p) => '; last full bill used $p% of the limit'),
      ].join();

  static String _cardCounts(CardCheck check) =>
      '; ${check.count == 1 ? 'last bill' : 'last ${check.count} bills'}: paid in full ${check.paidInFull}, on time ${check.onTime}';

  static String _earlierWeeks(Iterable<PayCycle> weeks, List<Entry> entries) {
    final List<String> rows = weeks.map((PayCycle week) {
      final List<Entry> inWeek = entries.where((Entry e) => week.contains(e.date)).toList();
      return '${week.start.toIso()}..${week.end.toIso()} '
          '${_money.digits(_sum(inWeek, EntryKind.spent))}/${_money.digits(_sum(inWeek, EntryKind.got))}';
    }).toList();
    return 'Earlier weeks (spent/got): ${rows.join('; ')}';
  }

  static String _entrySection(Iterable<Entry> entries, _Names names, {required bool hideNotes}) => <String>[
    'Entries (CSV):',
    hideNotes ? 'date,amount,kind,category' : 'date,amount,kind,category,note',
    ...entries.map(
      (Entry e) => <String>[
        e.date.toIso(),
        '${e.amount.floorMajor}',
        e.kind == EntryKind.cardPaid ? _cardBillKind : e.kind.name,
        // why: a saving's, a card bill's and a fix's categories are hidden and not in the list, so they
        // are named here; a *Used* entry is filed under its saving's category (D120, D123, D188).
        if (e.isNotLogged)
          _notLoggedCategory
        else
          switch (e.kind) {
            EntryKind.saved || EntryKind.used => _savingsCategory,
            EntryKind.cardPaid => _cardBillCategory,
            EntryKind.spent || EntryKind.got => PromptCsv.field(names.nameOf(e.categoryId)),
          },
        if (!hideNotes) PromptCsv.field(e.note ?? ''),
      ].join(','),
    ),
  ].join('\n');

  static String _task(PromptInput input, PromptChoice choice) => switch (choice.goal) {
    AskGoal.reviewMonth =>
      'Task: Tell me how this period went. Give: 1) 3 things that stand out, good or bad, with ₹ amounts '
          '2) the one change that would save the most, and how much a month 3) one habit worth keeping.',
    AskGoal.helpMeSave =>
      'Task: Show me where I can save. Give 5 specific cuts, easiest first, each with how much it saves a month, '
          "then the total. Don't cut rent, EMIs, other fixed bills or health.",
    AskGoal.makeBudget =>
      'Task: Suggest a spending limit per category for one pay cycle. Together they must fit my income after fixed '
          'bills and savings. Show a table: category, limit in ₹, one short reason.',
    AskGoal.onTrack =>
      "Task: Will my money last ${input.endsAtMonthEnd ? 'the month' : 'till payday'}? Use the numbers from my app as correct; don't recalculate them. "
          'Tell me which 1–2 categories are pushing my pace up and one thing to change this week.',
    AskGoal.ownQuestion => 'My question: ${choice.question.trim()}',
  };

  // why: a fix is a correction, neither spending nor income, so the totals leave it out (C10).
  static Money _sum(Iterable<Entry> entries, EntryKind kind) =>
      entries.where((Entry e) => e.kind == kind && !e.isNotLogged).fold(Money.zero, (Money total, Entry e) => total + e.amount);
}

/// Categories by id, with the name each is shown under.
final class _Names {
  _Names(List<Category> categories, this._nameOf) : _byId = <int, Category>{for (final Category c in categories) c.id: c};

  final Map<int, Category> _byId;
  final String Function(Category) _nameOf;

  // why: categories are a fixed seed list that never shrinks (BR-11) and entries reference them
  // by foreign key, so every id an entry carries resolves.
  Category of(int id) => _byId[id]!;

  String nameOf(int id) => _nameOf(of(id));
}

/// One prompt being built: the lines before the CSV, the period's entries and its weeks.
final class _Draft {
  const _Draft({
    required this.head,
    required this.entries,
    required this.weeks,
    required this.names,
    required this.choice,
    required this.task,
  });

  final String head;
  final List<Entry> entries;
  final List<PayCycle> weeks;
  final _Names names;
  final PromptChoice choice;

  /// The last line: the goal's task, or the user's own question.
  final String task;

  /// The full prompt with the [grouped] oldest weeks summarised instead of listed.
  PromptText grouping(int grouped) {
    final CalendarDate listedFrom = grouped == 0 ? weeks.first.start : weeks[grouped - 1].end.addDays(1);
    final String text = <String>[
      head,
      if (grouped > 0) PromptBuilder._earlierWeeks(weeks.take(grouped), entries),
      PromptBuilder._entrySection(entries.where((Entry e) => !e.date.isBefore(listedFrom)), names, hideNotes: choice.hideNotes),
      '',
      task,
    ].join('\n');
    return PromptText(text: text, entryCount: entries.length, groupedWeeks: grouped);
  }
}
