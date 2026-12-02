import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hisaab/ledger/ledger.dart';

void main() {
  group('CardInterest (BR-27, D252)', () {
    const List<(int, String)> shown = <(int, String)>[(375, '3.75%'), (350, '3.50%'), (5, '0.05%'), (1, '0.01%'), (999, '9.99%'), (100, '1.00%')];
    for (final (int hundredths, String text) in shown) {
      test('$hundredths hundredths read "$text"', () {
        expect(CardInterest.of(hundredths).map((CardInterest i) => i.percentText), Option<String>.of(text));
      });
    }

    for (final int outside in <int>[0, -1, 1000]) {
      test('$outside is no rate', () {
        expect(CardInterest.of(outside), const Option<CardInterest>.none());
      });
    }

    test('compares by value', () {
      expect(CardInterest.of(375), CardInterest.of(375));
      expect(CardInterest.of(375), isNot(CardInterest.of(376)));
    });
  });
}
