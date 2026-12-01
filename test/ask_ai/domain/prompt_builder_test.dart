import 'package:hisaab/ask_ai/domain/ask_goal.dart';
import 'package:hisaab/ask_ai/domain/entities/prompt_choice.dart';
import 'package:hisaab/ask_ai/domain/entities/prompt_text.dart';
import 'package:hisaab/ask_ai/domain/prompt_builder.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/core/time/pay_rule.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../helpers/fixtures/ask_ai/prompt_input.dart';
import '../../helpers/fixtures/ledger/categories.dart';
import '../../helpers/fixtures/ledger/worked_example.dart';

const String _golden =
    'You are a friendly money coach for someone in India. Reply in simple English, under 200 words.\n'
    'Use only the numbers below. Write amounts in ₹ with Indian grouping (₹1,25,000).\n'
    "If there is too little data to judge, say so. Don't name specific stocks, funds, loans or apps.\n"
    'Context: income ₹45,000/month (payday 4th), currency INR, period 2026-10-04..2026-11-03, today 2026-10-26.\n'
    'Spent ₹27,570, got ₹45,000. By category: Food 19,010; Home 8,200; Shopping 240; Travel 120.\n'
    'Recurring bills: Electricity 1,200 monthly on day 29; Rent 8,200 monthly on day 5.\n'
    '\n'
    'Entries (CSV):\n'
    'date,amount,kind,category,note\n'
    '2026-10-04,45000,got,Money in,\n'
    '2026-10-05,8200,spent,Home,\n'
    '2026-10-20,18950,spent,Food,\n'
    '2026-10-26,60,spent,Food,Chai & samosa\n'
    '2026-10-26,120,spent,Travel,Auto to office\n'
    '2026-10-26,240,spent,Shopping,Groceries\n'
    '\n'
    'Task: Tell me how this period went. Give: 1) 3 things that stand out, good or bad, with ₹ amounts 2) the one change that would save the most, and how much a month 3) one habit worth keeping.';

Entry _entry(int id, int rupees, CalendarDate date, {int categoryId = SeedCategoryIds.food, String? note}) => Entry(
  id: id,
  amount: Money.fromMajor(rupees),
  kind: EntryKind.spent,
  categoryId: categoryId,
  date: date,
  createdAt: DateTime(date.year, date.month, date.day),
  note: note,
);

PromptText _build({PromptChoice choice = const PromptChoice(), List<Entry>? entries}) =>
    PromptBuilder.build(workedPromptInput(entries: entries), choice, nameOf: englishName);

List<String> _lines(PromptText prompt) => prompt.text.split('\n');

void main() {
  group('PromptBuilder.build (BR-15)', () {
    test('builds the worked example byte for byte', () {
      final PromptText prompt = _build();
      expect(prompt.text, _golden);
      expect(prompt.entryCount, 6);
      expect(prompt.groupedWeeks, 0);
    });

    test('same input gives identical text', () {
      expect(_build().text, _build().text);
    });

    test('hideNotes drops the note column', () {
      final PromptText prompt = _build(choice: const PromptChoice(hideNotes: true));
      expect(
        _lines(prompt),
        containsAllInOrder(<String>['date,amount,kind,category', '2026-10-04,45000,got,Money in', '2026-10-26,60,spent,Food']),
      );
      expect(prompt.text, isNot(contains('Chai')));
      expect(prompt.text, isNot(contains('note')));
    });

    test('a note with a comma stays one field', () {
      final PromptText prompt = _build(entries: <Entry>[_entry(1, 90, WorkedExample.today, note: 'Rice, dal')]);
      expect(_lines(prompt), contains('2026-10-26,90,spent,Food,"Rice, dal"'));
    });

    test('a renamed category with a comma is quoted in CSV', () {
      final List<Category> categories = <Category>[
        for (final Category c in seedCategories)
          c.id == SeedCategoryIds.food
              ? Category(id: c.id, key: c.key, iconKey: c.iconKey, kind: c.kind, sort: c.sort, customName: 'Food, snacks')
              : c,
      ];
      final PromptText prompt = PromptBuilder.build(
        workedPromptInput(entries: <Entry>[_entry(1, 90, WorkedExample.today)], categories: categories),
        const PromptChoice(),
        nameOf: englishName,
      );
      expect(_lines(prompt), contains('2026-10-26,90,spent,"Food, snacks",'));
    });

    test('a category limit shows in the summary', () {
      final List<Category> categories = <Category>[
        for (final Category c in seedCategories)
          c.id == SeedCategoryIds.food
              ? Category(
                  id: c.id,
                  key: c.key,
                  iconKey: c.iconKey,
                  kind: c.kind,
                  sort: c.sort,
                  limit: Option<Money>.of(Money.fromMajor(10000)),
                )
              : c,
      ];
      final PromptText prompt = PromptBuilder.build(workedPromptInput(categories: categories), const PromptChoice(), nameOf: englishName);
      expect(
        _lines(prompt)[4],
        'Spent ₹27,570, got ₹45,000. By category: Food 19,010 (limit 10,000 a pay cycle); Home 8,200; Shopping 240; Travel 120.',
      );
    });

    test('equal spends keep the fixed category order', () {
      final PromptText prompt = _build(
        entries: <Entry>[
          _entry(1, 100, WorkedExample.today, categoryId: SeedCategoryIds.travel),
          _entry(2, 100, WorkedExample.today),
        ],
      );
      expect(_lines(prompt)[4], 'Spent ₹200, got ₹0. By category: Food 100; Travel 100.');
    });

    test('last three cycles widens the period and the entries', () {
      final PromptText prompt = _build(
        choice: const PromptChoice(period: AskPeriod.lastThreeCycles),
        entries: <Entry>[...WorkedExample.entries, _entry(7, 300, const CalendarDate(2026, 9, 10))],
      );
      expect(_lines(prompt)[3], contains('period 2026-08-04..2026-11-03'));
      expect(prompt.entryCount, 7);
      expect(_lines(prompt)[9], '2026-09-10,300,spent,Food,');
    });

    test('this cycle leaves out older entries', () {
      final PromptText prompt = _build(entries: <Entry>[...WorkedExample.entries, _entry(7, 300, const CalendarDate(2026, 9, 10))]);
      expect(prompt.entryCount, 6);
      expect(prompt.text, isNot(contains('2026-09-10')));
    });

    test('entries after today are left out', () {
      final PromptText prompt = _build(entries: <Entry>[...WorkedExample.entries, _entry(7, 300, const CalendarDate(2026, 10, 27))]);
      expect(prompt.entryCount, 6);
      expect(prompt.text, isNot(contains('2026-10-27')));
    });

    test('no bills and no spends read none', () {
      final PromptText prompt = PromptBuilder.build(
        workedPromptInput(entries: const <Entry>[], bills: const <RecurringRule>[]),
        const PromptChoice(),
        nameOf: englishName,
      );
      expect(_lines(prompt)[4], 'Spent ₹0, got ₹0. By category: none.');
      expect(_lines(prompt)[5], 'Recurring bills: none.');
      expect(prompt.entryCount, 0);
    });

    test('a bill that is not monthly names its frequency', () {
      final RecurringRule gym = RecurringRule(
        id: 9,
        label: 'Gym',
        amount: Money.fromMajor(500),
        kind: EntryKind.spent,
        categoryId: SeedCategoryIds.food,
        schedule: const Schedule(frequency: Frequency.weekly, anchor: CalendarDate(2026, 10, 5)),
        nextDue: const CalendarDate(2026, 10, 27),
      );
      final PromptText prompt = PromptBuilder.build(
        workedPromptInput(bills: <RecurringRule>[gym]),
        const PromptChoice(),
        nameOf: englishName,
      );
      expect(_lines(prompt)[5], 'Recurring bills: Gym 500 weekly.');
    });

    group('facts line from the app (BR-15)', () {
      List<String> lines({
        Option<CycleSummary> summary = const Option<CycleSummary>.none(),
        List<RecurringRule> savings = const <RecurringRule>[],
        PayRule payRule = const MonthlyOnDay(4),
      }) => _lines(
        PromptBuilder.build(
          workedPromptInput(summary: summary, savings: savings, payRule: payRule),
          const PromptChoice(),
          nameOf: englishName,
        ),
      );

      test("follows the context line with Home's numbers and the savings (D120)", () {
        expect(
          lines(summary: Option<CycleSummary>.of(workedSummary()), savings: <RecurringRule>[WorkedExample.rd])[4],
          'From my app, and correct: safe to spend today ₹1,430; at this pace it lasts till payday with about ₹9,300 spare; '
          'I save ₹5,000 a month (RD on the 10th).',
        );
      });

      test('two savings are added up and listed soonest first', () {
        final RecurringRule chit = RecurringRule(
          id: 9,
          label: 'Chit',
          amount: Money.fromMajor(500),
          kind: EntryKind.saved,
          categoryId: 11,
          schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 10, 15)),
          nextDue: const CalendarDate(2026, 11, 15),
        );
        expect(
          lines(summary: Option<CycleSummary>.of(workedSummary()), savings: <RecurringRule>[chit, WorkedExample.rd])[4],
          endsWith('I save ₹5,500 a month (RD on the 10th, Chit on the 15th).'),
        );
      });

      test('leaves out the savings clause when there are none', () {
        expect(
          lines(summary: Option<CycleSummary>.of(workedSummary()))[4],
          'From my app, and correct: safe to spend today ₹1,430; at this pace it lasts till payday with about ₹9,300 spare.',
        );
      });

      test('says when the money runs out at this pace', () {
        expect(
          lines(summary: Option<CycleSummary>.of(workedSummary(forecast: const RunsOut(CalendarDate(2026, 11, 1)))))[4],
          'From my app, and correct: safe to spend today ₹1,430; at this pace it runs out on 2026-11-01.',
        );
      });

      test('leaves out the forecast while it is too early to judge a pace', () {
        expect(
          lines(summary: Option<CycleSummary>.of(workedSummary(forecast: const TooEarlyToForecast())))[4],
          'From my app, and correct: safe to spend today ₹1,430.',
        );
      });

      test('reads ₹0 safe today when today is over, as Home does', () {
        final CycleSummary over = CycleSummary(
          cycle: workedCycles.first,
          today: WorkedExample.today,
          pool: Money.fromMajor(16650),
          todayShare: Money.fromMajor(1850),
          spentToday: Money.fromMajor(2000),
          tomorrowShare: Option<Money>.of(Money.fromMajor(1831)),
          state: OverToday(Money.fromMajor(150)),
          forecast: const LastsTillPayday(Money(0)),
          earliestEntryDate: workedCycles[1].start,
        );
        expect(lines(summary: Option<CycleSummary>.of(over))[4], startsWith('From my app, and correct: safe to spend today ₹0;'));
      });

      test('irregular income keeps the forecast, as Home does', () {
        expect(
          lines(summary: Option<CycleSummary>.of(workedSummary()), payRule: const IrregularIncome())[4],
          contains('lasts till payday with about ₹9,300 spare'),
        );
      });

      test('a cycle that ends at month end lasts till month end, as Home says (D117)', () {
        expect(
          lines(summary: Option<CycleSummary>.of(workedSummary(endsAtMonthEnd: true)), payRule: const IrregularIncome())[4],
          contains('at this pace it lasts till month end with about ₹9,300 spare'),
        );
      });

      String contextLine(Money carriedIn) => _lines(
        PromptBuilder.build(
          workedPromptInput(summary: Option<CycleSummary>.of(workedSummary(carriedIn: carriedIn))),
          const PromptChoice(),
          nameOf: englishName,
        ),
      ).firstWhere((String line) => line.startsWith('Context: '));

      test('prompt context states the carry (BR-26)', () {
        expect(
          contextLine(Money.fromMajor(4400)),
          'Context: income ₹45,000/month (payday 4th), currency INR, period 2026-10-04..2026-11-03, today 2026-10-26, '
          'carried in +₹4,400 from earlier periods.',
        );
      });

      test('prompt context states a carried shortfall with a minus', () {
        expect(contextLine(Money.fromMajor(-3100)), endsWith('today 2026-10-26, carried in -₹3,100 from earlier periods.'));
      });

      test('prompt context omits it at zero', () {
        expect(contextLine(Money.zero), endsWith('today 2026-10-26.'));
      });

      test('no income on Home means no facts line', () {
        expect(lines(summary: Option<CycleSummary>.of(workedSummary(state: const NoIncome())))[4], startsWith('Spent '));
      });

      test('a past cycle has no summary, so no facts line', () {
        expect(lines()[4], startsWith('Spent '));
      });
    });

    test('a saved entry is listed as kind saved, category savings (D120)', () {
      final PromptText prompt = _build(entries: <Entry>[
        ...WorkedExample.entries,
        Entry(
          id: 50,
          amount: Money.fromMajor(5000),
          kind: EntryKind.saved,
          categoryId: 11,
          date: const CalendarDate(2026, 10, 10),
          createdAt: WorkedExample.now,
          recurringId: 4,
          note: 'RD',
        ),
      ]);
      expect(_lines(prompt), contains('2026-10-10,5000,saved,savings,RD'));
    });

    test('a card bill is listed as kind card_bill_paid, category card bill (D123)', () {
      final PromptText prompt = _build(entries: <Entry>[
        ...WorkedExample.entries,
        Entry(
          id: 51,
          amount: Money.fromMajor(8000),
          kind: EntryKind.cardPaid,
          categoryId: 12,
          date: const CalendarDate(2026, 10, 20),
          createdAt: WorkedExample.now,
          recurringId: 9,
          note: 'Credit card',
        ),
      ]);
      expect(_lines(prompt), contains('2026-10-20,8000,card_bill_paid,card bill,Credit card'));
      expect(_lines(prompt)[4], startsWith('Spent ₹27,570, got ₹45,000.'));
    });

    test('a changing bill and a card bill are marked in the bills line (D123)', () {
      RecurringRule rule(int id, String label, int rupees, AmountMode mode) => RecurringRule(
            id: id,
            label: label,
            amount: Money.fromMajor(rupees),
            kind: EntryKind.spent,
            categoryId: SeedCategoryIds.bills,
            schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 10, 20)),
            nextDue: const CalendarDate(2026, 11, 20),
            amountMode: mode,
          );
      final PromptText prompt = PromptBuilder.build(
        workedPromptInput(bills: <RecurringRule>[rule(8, 'Electricity', 1200, AmountMode.varies), rule(9, 'Credit card', 8000, AmountMode.card)]),
        const PromptChoice(),
        nameOf: englishName,
      );
      expect(
        _lines(prompt)[5],
        'Recurring bills: Electricity monthly on day 20 (changes, about 1,200); '
        'Credit card 8,000 monthly on day 20 (credit card; purchases already listed).',
      );
    });

    group('task line per goal', () {
      const Map<AskGoal, String> tasks = <AskGoal, String>{
        AskGoal.reviewMonth:
            'Task: Tell me how this period went. Give: 1) 3 things that stand out, good or bad, with ₹ amounts 2) the one change that would save the most, and how much a month 3) one habit worth keeping.',
        AskGoal.helpMeSave:
            "Task: Show me where I can save. Give 5 specific cuts, easiest first, each with how much it saves a month, then the total. Don't cut rent, EMIs, other fixed bills or health.",
        AskGoal.makeBudget:
            'Task: Suggest a spending limit per category for one pay cycle. Together they must fit my income after fixed bills and savings. Show a table: category, limit in ₹, one short reason.',
        AskGoal.onTrack:
            "Task: Will my money last till payday? Use the numbers from my app as correct; don't recalculate them. Tell me which 1–2 categories are pushing my pace up and one thing to change this week.",
      };
      for (final MapEntry<AskGoal, String> task in tasks.entries) {
        test('${task.key.name} ends with its task line', () {
          expect(_lines(_build(choice: PromptChoice(goal: task.key))).last, task.value);
        });
      }

      test('a month-end cycle asks whether it lasts the month (D117)', () {
        final PromptText prompt = PromptBuilder.build(
          workedPromptInput(summary: Option<CycleSummary>.of(workedSummary(endsAtMonthEnd: true))),
          const PromptChoice(goal: AskGoal.onTrack),
          nameOf: englishName,
        );
        expect(
          _lines(prompt).last,
          "Task: Will my money last the month? Use the numbers from my app as correct; don't recalculate them. Tell me which 1–2 categories are pushing my pace up and one thing to change this week.",
        );
      });

      test('own question is trimmed', () {
        final PromptText prompt = _build(
          choice: const PromptChoice(goal: AskGoal.ownQuestion, question: '  Can I buy a bike?  '),
        );
        expect(_lines(prompt).last, 'My question: Can I buy a bike?');
      });
    });

    group('payday wording per pay rule', () {
      String context(PayRule rule, {Option<RecurringRule>? income}) => _lines(
        PromptBuilder.build(
          workedPromptInput(payRule: rule, incomeRule: income),
          const PromptChoice(),
          nameOf: englishName,
        ),
      )[3];

      test('last day of the month', () {
        expect(context(const LastDayOfMonth()), startsWith('Context: income ₹45,000/month (payday last day of the month),'));
      });

      test('weekly pay reads per week and names the weekday', () {
        final RecurringRule weekly = WorkedExample.salary.copyWith(
          amount: Money.fromMajor(10000),
          schedule: const Schedule(frequency: Frequency.weekly, anchor: CalendarDate(2026, 10, 19)),
        );
        expect(
          context(const WeeklyOn(DateTime.monday), income: Option<RecurringRule>.of(weekly)),
          startsWith('Context: income ₹10,000/week (paid every Monday),'),
        );
      });

      for (final (Frequency frequency, String per) in <(Frequency, String)>[
        (Frequency.biweekly, '2 weeks'),
        (Frequency.yearly, 'year'),
      ]) {
        test('${frequency.name} income reads per $per', () {
          final RecurringRule income = WorkedExample.salary.copyWith(
            schedule: Schedule(frequency: frequency, anchor: const CalendarDate(2026, 10, 4)),
          );
          expect(
            context(const IrregularIncome(), income: Option<RecurringRule>.of(income)),
            startsWith('Context: income ₹45,000/$per (no fixed payday),'),
          );
        });
      }

      test('no income rule reads varies', () {
        expect(context(const IrregularIncome(), income: const Option<RecurringRule>.none()), startsWith('Context: income varies,'));
      });

      test('irregular income with a rule says no fixed payday', () {
        expect(context(const IrregularIncome()), startsWith('Context: income ₹45,000/month (no fixed payday),'));
      });

      const Map<int, String> ordinals = <int, String>{
        1: '1st', 2: '2nd', 3: '3rd', 4: '4th', 11: '11th', 12: '12th', 13: '13th', //
        21: '21st', 22: '22nd', 23: '23rd', 31: '31st',
      };
      for (final MapEntry<int, String> ordinal in ordinals.entries) {
        test('payday ${ordinal.key} reads ${ordinal.value}', () {
          expect(context(MonthlyOnDay(ordinal.key)), contains('(payday ${ordinal.value})'));
        });
      }
    });
  });
  group('PromptBuilder a Used entry (BR-15, BR-19, D188)', () {
    const String usedClause =
        'Entries of kind "used" are costs the user paid from money they had already set aside in a saving, '
        'such as a yearly insurance bill. That money was counted when it was put in, so it is not spending '
        'in this period and does not change the daily number. Do not add it to spending.';

    Entry usedEntry({int id = 7, int rupees = 4000, CalendarDate date = const CalendarDate(2026, 10, 20), String? note = 'Insurance'}) => Entry(
          id: id,
          amount: Money.fromMajor(rupees),
          kind: EntryKind.used,
          categoryId: 11,
          date: date,
          createdAt: WorkedExample.now,
          note: note,
          savingId: 5,
        );

    const String goldenWithUsed =
        'You are a friendly money coach for someone in India. Reply in simple English, under 200 words.\n'
        'Use only the numbers below. Write amounts in ₹ with Indian grouping (₹1,25,000).\n'
        "If there is too little data to judge, say so. Don't name specific stocks, funds, loans or apps.\n"
        'Context: income ₹45,000/month (payday 4th), currency INR, period 2026-10-04..2026-11-03, today 2026-10-26.\n'
        'Entries of kind "used" are costs the user paid from money they had already set aside in a saving, '
        'such as a yearly insurance bill. That money was counted when it was put in, so it is not spending '
        'in this period and does not change the daily number. Do not add it to spending.\n'
        'Spent ₹27,570, got ₹45,000. By category: Food 19,010; Home 8,200; Shopping 240; Travel 120.\n'
        'Recurring bills: Electricity 1,200 monthly on day 29; Rent 8,200 monthly on day 5.\n'
        '\n'
        'Entries (CSV):\n'
        'date,amount,kind,category,note\n'
        '2026-10-04,45000,got,Money in,\n'
        '2026-10-05,8200,spent,Home,\n'
        '2026-10-20,18950,spent,Food,\n'
        '2026-10-20,4000,used,savings,Insurance\n'
        '2026-10-26,60,spent,Food,Chai & samosa\n'
        '2026-10-26,120,spent,Travel,Auto to office\n'
        '2026-10-26,240,spent,Shopping,Groceries\n'
        '\n'
        'Task: Tell me how this period went. Give: 1) 3 things that stand out, good or bad, with ₹ amounts 2) the one change that would save the most, and how much a month 3) one habit worth keeping.';

    test('an export with no used entry is byte-identical to the existing golden', () {
      expect(_build().text, _golden);
      expect(_build().text, isNot(contains('"used"')));
    });

    test('golden: an export with a used entry', () {
      final PromptText prompt = _build(entries: <Entry>[...WorkedExample.entries, usedEntry()]);

      expect(prompt.text, goldenWithUsed);
      expect(prompt.entryCount, 7);
    });

    test("a used entry's CSV row is date,amount,used,savings,<saving name>", () {
      final PromptText prompt = _build(entries: <Entry>[...WorkedExample.entries, usedEntry()]);

      expect(_lines(prompt), contains('2026-10-20,4000,used,savings,Insurance'));
    });

    test('with notes hidden the used row has no note column', () {
      final PromptText prompt = _build(
        choice: const PromptChoice(hideNotes: true),
        entries: <Entry>[...WorkedExample.entries, usedEntry()],
      );

      expect(_lines(prompt), contains('2026-10-20,4000,used,savings'));
      expect(prompt.text, isNot(contains('Insurance')));
    });

    test('the used clause comes right after the facts line, before the summary', () {
      final PromptText prompt = PromptBuilder.build(
        workedPromptInput(
          entries: <Entry>[...WorkedExample.entries, usedEntry()],
          summary: Option<CycleSummary>.of(workedSummary()),
        ),
        const PromptChoice(),
        nameOf: englishName,
      );
      final List<String> lines = _lines(prompt);

      expect(lines[4], startsWith('From my app, and correct:'));
      expect(lines[5], usedClause);
      expect(lines[6], startsWith('Spent '));
    });

    test('the clause is stated once however many used entries there are', () {
      final PromptText prompt = _build(
        entries: <Entry>[...WorkedExample.entries, usedEntry(), usedEntry(id: 8, rupees: 500)],
      );

      expect(_lines(prompt).where((String line) => line == usedClause), hasLength(1));
    });

    test('used is in no category total and no weekly total (spent/got)', () {
      final PromptText prompt = _build(entries: <Entry>[...WorkedExample.entries, usedEntry()]);

      expect(_lines(prompt), contains('Spent ₹27,570, got ₹45,000. By category: Food 19,010; Home 8,200; Shopping 240; Travel 120.'));
      expect(prompt.text, isNot(contains('Savings 4000')));
    });

    test('a used entry in a grouped older week is not counted as spending (D64)', () {
      final List<Entry> entries = <Entry>[
        Entry(
          id: 1,
          amount: Money.fromMajor(45000),
          kind: EntryKind.got,
          categoryId: SeedCategoryIds.salary,
          date: const CalendarDate(2026, 10, 4),
          createdAt: WorkedExample.now,
          note: 'x' * 12000,
        ),
        usedEntry(id: 2, rupees: 5000, date: const CalendarDate(2026, 10, 6)),
        ...WorkedExample.entries.skip(1),
      ];

      final PromptText prompt = _build(entries: entries);

      expect(prompt.groupedWeeks, greaterThan(0));
      expect(_lines(prompt), contains('Earlier weeks (spent/got): 2026-10-04..2026-10-10 8,200/45,000'));
      expect(_lines(prompt), contains(usedClause));
    });

    test('a saving name with a comma is quoted', () {
      final PromptText prompt = _build(entries: <Entry>[...WorkedExample.entries, usedEntry(note: 'Car, home insurance')]);

      expect(_lines(prompt), contains('2026-10-20,4000,used,savings,"Car, home insurance"'));
    });

    test('a used entry with no note leaves the note empty', () {
      final PromptText prompt = _build(entries: <Entry>[...WorkedExample.entries, usedEntry(note: null)]);

      expect(_lines(prompt), contains('2026-10-20,4000,used,savings,'));
    });
  });

}
