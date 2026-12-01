import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/money/money_formatter.dart';
import 'package:hisaab/l10n/gen/app_localizations.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/spends/domain/affordability.dart';
import 'package:hisaab/spends/presentation/afford_copy.dart';
import 'package:hisaab/spends/presentation/bloc/afford_state.dart';
import 'package:material_ui/material_ui.dart';

Money _r(int rupees) => Money.fromMajor(rupees);

// why: the worked numbers of FR-SP-9 (room 32,000, usual 750) with the BR-24 carry.
AffordAnswered _answered({required int price, int? have, int carryNext = 0}) {
  final AffordDraft draft = AffordDraft(name: 'Laptop', price: price, saidYes: have != null, have: _r(have ?? 0));
  return AffordAnswered(
    draft,
    answer: Affordability.answer(AffordInputs(
      price: draft.priceMoney,
      have: draft.haveMoney,
      room: _r(32000),
      days: 30,
      usual: Some<Money>(_r(750)),
      carryNext: _r(carryNext),
    )),
    usual: Some<Money>(_r(750)),
    doneBy: const None(),
    existing: const Option<RecurringRule>.none(),
  );
}

void main() {
  late AppLocalizations strings;
  late AffordWords shown;
  late AffordWords spoken;

  setUpAll(() async {
    strings = await AppLocalizations.delegate.load(const Locale('en', 'IN'));
    shown = AffordCopy.words(MoneyFormatter(), strings, spoken: false);
    spoken = AffordCopy.words(MoneyFormatter(), strings, spoken: true);
  });

  String fromSavingsWay(AffordAnswered state) => AffordCopy.ways(state, strings, shown).first.line;

  group('AffordCopy.sentences with what is spare at payday (FR-SP-9 AC-4, BR-24, BR-26)', () {
    test('the spare money covers the rest: use your ₹60,000 and ₹4,400 from what is spare', () {
      expect(
        AffordCopy.sentences(_answered(price: 64400, have: 60000, carryNext: 4400), strings, shown),
        <String>["Use your ₹60,000 and ₹4,400 from what's spare at payday, at this pace."],
      );
    });

    test('after Nothing yet, it is paid from what is spare alone', () {
      expect(
        AffordCopy.sentences(_answered(price: 4000, carryNext: 4400), strings, shown),
        <String>["Pay it from what's spare at payday, at this pace."],
      );
    });

    test('TalkBack hears the amounts spoken', () {
      expect(
        AffordCopy.sentences(_answered(price: 64400, have: 60000, carryNext: 4400), strings, spoken),
        <String>["Use your 60,000 rupees and 4,400 rupees from what's spare at payday, at this pace."],
      );
    });

    test('what was put away alone still pays it from what you saved', () {
      expect(
        AffordCopy.sentences(_answered(price: 64400, have: 64400, carryNext: 4400), strings, shown),
        <String>["Pay it from the ₹64,400 you've saved."],
      );
    });
  });

  group('AffordCopy.ways From savings with what is spare at payday (FR-SP-9 AC-5)', () {
    test('covered with the spare money names the rest', () {
      expect(fromSavingsWay(_answered(price: 64400, have: 60000, carryNext: 4400)), 'Covered, with ₹4,400 spare at payday.');
    });

    test('covered by the saved money alone keeps the old line', () {
      expect(fromSavingsWay(_answered(price: 64400, have: 64400, carryNext: 4400)), 'Covered. ₹64,400 saved for it.');
    });

    test('short after the spare money says so', () {
      expect(
        fromSavingsWay(_answered(price: 127000, have: 60000, carryNext: 4400)),
        "₹60,000 saved. Short by ₹62,600, after what's spare at payday.",
      );
    });

    test('nothing saved, short after the spare money says so', () {
      expect(
        fromSavingsWay(_answered(price: 127000, carryNext: 4400)),
        "Nothing saved yet. Short by ₹1,22,600, after what's spare at payday.",
      );
    });

    test('nothing saved with nothing spare at payday keeps the old line', () {
      expect(fromSavingsWay(_answered(price: 127000, carryNext: 0)), 'Nothing saved yet. Short by ₹1,27,000.');
    });

    test('short with nothing spare at payday keeps the old line', () {
      expect(fromSavingsWay(_answered(price: 127000, have: 60000, carryNext: -1000)), '₹60,000 saved. Short by ₹67,000.');
    });
  });
}
