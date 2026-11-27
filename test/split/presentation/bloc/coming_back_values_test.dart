import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/split/presentation/bloc/coming_back_event.dart';
import 'package:hisaab/split/presentation/bloc/coming_back_state.dart';
import 'package:hisaab/split/presentation/bloc/got_back_event.dart';

import '../../../helpers/fixtures/split/coming_back_people.dart';

final PersonBalance _rahul = PersonBalance(
  person: ComingBackPeople.rahul,
  owed: Money.fromMajor(600),
  items: const <OwedItem>[],
  since: const CalendarDate(2026, 10, 26),
);

final Payback _payback = Payback(id: 1, personId: 1, amount: Money.fromMajor(100), date: const CalendarDate(2026, 10, 31));

final WriteOffOutcome _outcome = WriteOffOutcome(person: ComingBackPeople.rahul, amount: Money.fromMajor(600), previous: const <({int entryId, int personId, Money amount})>[]);

void main() {
  group('Coming back events and states', () {
    test('events compare by value', () {
      expect(const ComingBackLoadRequested(), const ComingBackLoadRequested());
      expect(ComingBackGiven(_rahul, Money.fromMajor(100)), ComingBackGiven(_rahul, Money.fromMajor(100)));
      expect(ComingBackGiveUndone(_payback), ComingBackGiveUndone(_payback));
      expect(ComingBackWrittenOff(_rahul), ComingBackWrittenOff(_rahul));
      expect(ComingBackWriteOffUndone(_outcome), ComingBackWriteOffUndone(_outcome));
      expect(const GotBackKeyPressed('5'), isNot(const GotBackKeyPressed('6')));
      expect(const GotBackBackspacePressed(), const GotBackBackspacePressed());
    });

    test('only a ready list shows a notice', () {
      expect(const ComingBackLoading().noticeShown, isNull);
      expect(const ComingBackFailed().noticeShown, isNull);
      final ComingBackReady ready = ComingBackReady(
        balances: <PersonBalance>[_rahul],
        total: Money.fromMajor(600),
        notice: Option<ComingBackNotice>.of(WrittenOffNotice(_outcome)),
      );
      expect(ready.noticeShown, WrittenOffNotice(_outcome));
      expect(WrittenOffNotice(_outcome), isNot(GotNotice(_payback, 'Rahul')));
    });
  });
}
