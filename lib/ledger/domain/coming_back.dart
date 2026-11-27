import '../../core/money/money.dart';
import 'entities/owed_item.dart';
import 'entities/payback.dart';
import 'entities/person.dart';
import 'entities/person_balance.dart';
import 'entities/share_record.dart';

/// Who still owes the user money, oldest share cleared first (BR-25).
abstract final class ComingBack {
  /// Balances of people who still owe something, largest first, ties by name.
  ///
  /// Paybacks clear a person's oldest shares first (by date, then entry id).
  static List<PersonBalance> balances(List<Person> people, List<ShareRecord> shares, List<Payback> paybacks) {
    final List<PersonBalance> all = people
        .map((Person p) => _balance(p, shares.where((ShareRecord s) => s.personId == p.id).toList(), paybacks))
        .nonNulls
        .toList();
    return all..sort((PersonBalance a, PersonBalance b) {
      final int byOwed = b.owed.compareTo(a.owed);
      return byOwed != 0 ? byOwed : a.person.name.compareTo(b.person.name);
    });
  }

  /// New share amounts that write off [balance], newest first; only shares that change are listed.
  static List<({int entryId, Money newAmount})> writeOff(PersonBalance balance) {
    final List<OwedItem> open = balance.items.where((OwedItem i) => !i.outstanding.isZero).toList()
      ..sort((OwedItem a, OwedItem b) => _byDateThenId(b.record, a.record));
    return open.map((OwedItem i) => (entryId: i.record.entryId, newAmount: i.record.amount - i.outstanding)).toList();
  }

  static PersonBalance? _balance(Person person, List<ShareRecord> own, List<Payback> paybacks) {
    if (own.isEmpty) {
      return null;
    }
    final List<ShareRecord> ordered = [...own]..sort(_byDateThenId);
    final Money paid = paybacks
        .where((Payback b) => b.personId == person.id)
        .fold(Money.zero, (Money sum, Payback b) => sum + b.amount);
    final List<OwedItem> items = ordered.fold<({Money credit, List<OwedItem> items})>(
      (credit: paid, items: const <OwedItem>[]),
      (acc, ShareRecord r) {
        final Money cleared = acc.credit > r.amount ? r.amount : acc.credit;
        return (
          credit: acc.credit - cleared,
          items: [
            ...acc.items,
            OwedItem(record: r, outstanding: r.amount - cleared),
          ],
        );
      },
    ).items;
    final Money owed = items.fold(Money.zero, (Money sum, OwedItem i) => sum + i.outstanding);
    if (owed.amountMinor <= 0) {
      return null;
    }
    return PersonBalance(
      person: person,
      owed: owed,
      items: items,
      since: items.firstWhere((OwedItem i) => !i.outstanding.isZero).record.date,
    );
  }

  static int _byDateThenId(ShareRecord a, ShareRecord b) {
    final int byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.entryId.compareTo(b.entryId);
  }
}
