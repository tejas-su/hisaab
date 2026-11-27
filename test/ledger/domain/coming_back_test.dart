import 'package:flutter_test/flutter_test.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';

Money rs(int r) => Money.fromMajor(r);

Person person(int id, String name) => Person(id: id, name: name, lastUsedAt: DateTime(2026, 10, 1));

ShareRecord rec(int entry, int personId, int r, int day, {String? note}) => ShareRecord(
  entryId: entry,
  personId: personId,
  amount: rs(r),
  date: CalendarDate(2026, 10, day),
  categoryId: 1,
  note: note,
);

Payback back(int personId, int r) => Payback(id: 1, personId: personId, amount: rs(r), date: const CalendarDate(2026, 10, 30));

void main() {
  final Person rahul = person(1, 'Rahul');
  // Entry ids deliberately not in date order.
  final List<ShareRecord> rahulShares = <ShareRecord>[rec(3, 1, 600, 26), rec(1, 1, 600, 18), rec(2, 1, 300, 22)];

  test('payback clears the oldest shares first', () {
    final PersonBalance b = ComingBack.balances(
      <Person>[rahul],
      rahulShares,
      <Payback>[back(1, 500), back(1, 500)],
    ).single;
    expect(b.owed, rs(500));
    expect(b.items.map((OwedItem i) => i.record.entryId), <int>[1, 2, 3]);
    expect(b.items.map((OwedItem i) => i.outstanding), <Money>[Money.zero, Money.zero, rs(500)]);
    expect(b.since, const CalendarDate(2026, 10, 26));
  });

  test('same date orders by entry id', () {
    final PersonBalance b = ComingBack.balances(
      <Person>[rahul],
      <ShareRecord>[rec(9, 1, 100, 5), rec(4, 1, 100, 5)],
      const <Payback>[],
    ).single;
    expect(b.items.map((OwedItem i) => i.record.entryId), <int>[4, 9]);
  });

  test('people who owe nothing or have no shares are absent', () {
    final Person priya = person(2, 'Priya');
    final Person amit = person(3, 'Amit');
    final List<PersonBalance> out = ComingBack.balances(
      <Person>[rahul, priya, amit],
      <ShareRecord>[rec(1, 1, 600, 1), rec(2, 2, 300, 2)],
      <Payback>[back(1, 700), back(2, 300)],
    );
    expect(out, isEmpty);
  });

  test('sorted by owed descending, then name', () {
    final List<PersonBalance> out = ComingBack.balances(
      <Person>[person(1, 'Zed'), person(2, 'Amit'), person(3, 'Big')],
      <ShareRecord>[rec(1, 1, 100, 1), rec(2, 2, 100, 1), rec(3, 3, 900, 1)],
      <Payback>[back(9, 50)],
    );
    expect(out.map((PersonBalance b) => b.person.name), <String>['Big', 'Amit', 'Zed']);
  });

  test('E178: write off after a 1,000 payback reduces Dinner to 100', () {
    final PersonBalance b = ComingBack.balances(<Person>[rahul], rahulShares, <Payback>[back(1, 1000)]).single;
    expect(ComingBack.writeOff(b), <({int entryId, Money newAmount})>[(entryId: 3, newAmount: rs(100))]);
  });

  test('write off with no payback zeroes every share, newest first', () {
    final PersonBalance b = ComingBack.balances(<Person>[rahul], rahulShares, const <Payback>[]).single;
    expect(ComingBack.writeOff(b), <({int entryId, Money newAmount})>[
      (entryId: 3, newAmount: Money.zero),
      (entryId: 2, newAmount: Money.zero),
      (entryId: 1, newAmount: Money.zero),
    ]);
  });

  test('entities have value equality', () {
    expect(rec(1, 1, 5, 1), rec(1, 1, 5, 1));
    expect(
      OwedItem(record: rec(1, 1, 5, 1), outstanding: rs(1)),
      OwedItem(record: rec(1, 1, 5, 1), outstanding: rs(1)),
    );
    expect(back(1, 5), back(1, 5));
    expect(rahul, person(1, 'Rahul'));
    final List<ShareRecord> one = <ShareRecord>[rec(1, 1, 5, 1)];
    expect(
      ComingBack.balances(<Person>[rahul], one, const <Payback>[]),
      ComingBack.balances(<Person>[rahul], one, const <Payback>[]),
    );
  });
}
