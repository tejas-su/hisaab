import 'package:hisaab/ask_ai/domain/entities/prompt_choice.dart';
import 'package:hisaab/ask_ai/domain/entities/prompt_text.dart';
import 'package:hisaab/ask_ai/domain/prompt_builder.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../helpers/fixtures/ask_ai/prompt_input.dart';
import '../../helpers/fixtures/ledger/categories.dart';

const String _cardClause =
    'A credit card line\'s "paid in full" counts bills the user paid completely, not just the minimum, and "on time" counts bills '
    'paid by their due day. The limit use is the last bill paid in full divided by the card\'s limit. These come from the user\'s '
    'own answers in the app. Use them for credit card advice, such as interest and credit score habits. Do not count card bill '
    'payments as spending.';

RecurringRule _card({Option<Money> limit = const Option<Money>.none(), Option<CardInterest> interest = const Option<CardInterest>.none()}) =>
    RecurringRule(
      id: 9,
      label: 'Credit card',
      amount: Money.fromMajor(8000),
      kind: EntryKind.spent,
      categoryId: SeedCategoryIds.cardPaid,
      schedule: const Schedule(frequency: Frequency.monthly, anchor: CalendarDate(2026, 10, 20)),
      nextDue: const CalendarDate(2026, 11, 20),
      amountMode: AmountMode.card,
      cardLimit: limit,
      cardInterest: interest,
    );

CardCheck _check(List<CardAnswers> answers, {Option<int> percent = const Option<int>.none()}) => CardCheck(
      answers: answers,
      limitBill: percent.map((int _) => Money.fromMajor(8000)),
      limitUsedPercent: percent,
      tip: CardTip.allGood,
    );

const CardAnswers _good = CardAnswers(paidInFull: true, onTime: true);
const CardAnswers _part = CardAnswers(paidInFull: false, onTime: true);

List<String> _lines(PromptText prompt) => prompt.text.split('\n');

String _billsLine(PromptText prompt) => _lines(prompt).firstWhere((String l) => l.startsWith('Recurring bills:'));

void main() {
  group('PromptBuilder card check (BR-15, D253)', () {
    test('a card with no limit, rate or answers stays as before, with no explaining line', () {
      final PromptText prompt = PromptBuilder.build(workedPromptInput(bills: <RecurringRule>[_card()]), const PromptChoice(), nameOf: englishName);
      expect(_billsLine(prompt), 'Recurring bills: Credit card 8,000 monthly on day 20 (credit card; purchases already listed).');
      expect(prompt.text, isNot(contains(_cardClause)));
    });

    test('limit, rate, counts and limit use go inside the bracket, in order, with the explaining line', () {
      final PromptText prompt = PromptBuilder.build(
        workedPromptInput(
          bills: <RecurringRule>[_card(limit: Option<Money>.of(Money.fromMajor(100000)), interest: CardInterest.of(375))],
          cardChecks: <int, CardCheck>{9: _check(<CardAnswers>[_good, _good, _part, _good, _good, _good], percent: const Option<int>.of(8))},
        ),
        const PromptChoice(),
        nameOf: englishName,
      );
      expect(
        _billsLine(prompt),
        'Recurring bills: Credit card 8,000 monthly on day 20 (credit card; purchases already listed; limit 1,00,000; '
        'interest 3.75% a month; last 6 bills: paid in full 5, on time 6; last full bill used 8% of the limit).',
      );
      expect(_lines(prompt), contains(_cardClause));
    });

    test('a limit alone adds only the limit, and no explaining line', () {
      final PromptText prompt = PromptBuilder.build(
        workedPromptInput(bills: <RecurringRule>[_card(limit: Option<Money>.of(Money.fromMajor(50000)))]),
        const PromptChoice(),
        nameOf: englishName,
      );
      expect(_billsLine(prompt), contains('(credit card; purchases already listed; limit 50,000).'));
      expect(prompt.text, isNot(contains(_cardClause)));
    });

    test('one answered bill reads "last bill", and no limit use without a percent', () {
      final PromptText prompt = PromptBuilder.build(
        workedPromptInput(bills: <RecurringRule>[_card()], cardChecks: <int, CardCheck>{9: _check(<CardAnswers>[_part])}),
        const PromptChoice(),
        nameOf: englishName,
      );
      expect(_billsLine(prompt), contains('(credit card; purchases already listed; last bill: paid in full 0, on time 1).'));
    });
  });
}
