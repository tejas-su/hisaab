import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/data/mapper/entry_mapper.dart';
import 'package:hisaab/ledger/data/model/entry_model.dart';
import 'package:hisaab/ledger/ledger.dart';

EntryModel _model({int? full, int? onTime}) => EntryModel(
      id: 1,
      amountMinor: 800000,
      currency: 'INR',
      kind: 'card',
      categoryId: 12,
      date: '2026-10-26',
      createdAt: '2026-10-26T10:30:00.000',
      cardPaidFull: full,
      cardOnTime: onTime,
    );

Option<CardAnswers> _cardOf(EntryModel model) => EntryMapper.toEntity(model).getOrElse((Failure f) => fail(f.message)).card;

void main() {
  group('EntryMapper card answers (BR-27)', () {
    test('both columns read as answers', () {
      expect(_cardOf(_model(full: 1, onTime: 0)), const Option<CardAnswers>.of(CardAnswers(paidInFull: true, onTime: false)));
      expect(_cardOf(_model(full: 0, onTime: 1)), const Option<CardAnswers>.of(CardAnswers(paidInFull: false, onTime: true)));
    });

    test('none, or only one column, is no answer', () {
      expect(_cardOf(_model()), const Option<CardAnswers>.none());
      expect(_cardOf(_model(full: 1)), const Option<CardAnswers>.none());
      expect(_cardOf(_model(onTime: 1)), const Option<CardAnswers>.none());
    });

    test('a draft with answers writes both columns, one without writes neither', () {
      EntryModel modelOf(Option<CardAnswers> card) => EntryMapper.toModel(
            EntryDraft(amount: Money.fromMajor(8000), kind: EntryKind.cardPaid, categoryId: 12, date: const CalendarDate(2026, 10, 26), card: card),
            createdAt: DateTime(2026, 10, 26),
          );
      final Map<String, Object?> answered = modelOf(const Option<CardAnswers>.of(CardAnswers(paidInFull: true, onTime: false))).toRow();
      expect(answered['card_paid_full'], 1);
      expect(answered['card_on_time'], 0);
      final Map<String, Object?> plain = modelOf(const Option<CardAnswers>.none()).toRow();
      expect(plain.containsKey('card_paid_full'), isFalse);
      expect(plain.containsKey('card_on_time'), isFalse);
    });
  });
}
