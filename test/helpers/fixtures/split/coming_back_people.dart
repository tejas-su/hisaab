import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/ledger.dart';

import '../../fakes/fake_ledger_repository.dart';
import '../../fakes/fake_shares_repository.dart';

/// Mockup 55's *Coming back* story: Rahul owes ₹1,500 (Movie, Cab, Dinner since 18 Oct), Amit
/// ₹1,200 (Groceries, Dinner since 20 Oct) and Priya ₹600 (Dinner on 26 Oct); ₹3,300 in all.
abstract final class ComingBackPeople {
  static final Person rahul = Person(id: 1, name: 'Rahul', lastUsedAt: DateTime(2026, 10, 26));
  static final Person amit = Person(id: 2, name: 'Amit', lastUsedAt: DateTime(2026, 10, 26));
  static final Person priya = Person(id: 3, name: 'Priya', lastUsedAt: DateTime(2026, 10, 26));

  /// The entries' ids: Movie (Fun), Groceries (Food), Cab (Travel) and Dinner (Food).
  static const int movie = 101;
  static const int groceries = 102;
  static const int cab = 103;
  static const int dinner = 104;

  /// A shares repository holding the three people and their shares, linked to [ledger] (which
  /// should hold [entries]) so a share written off to ₹0 can be put back.
  static FakeSharesRepository repository(FakeLedgerRepository ledger) =>
      FakeSharesRepository(people: <Person>[rahul, amit, priya], ledger: ledger)..records.addAll(records);

  /// The four entries the shares are on, as the ledger holds them.
  static List<Entry> get entries => <Entry>[
    _entry(movie, 1800, const CalendarDate(2026, 10, 18), 5, 'Movie'),
    _entry(groceries, 1200, const CalendarDate(2026, 10, 20), 1, 'Groceries'),
    _entry(cab, 600, const CalendarDate(2026, 10, 22), 2, 'Cab'),
    _entry(dinner, 2400, const CalendarDate(2026, 10, 26), 1, 'Dinner'),
  ];

  /// Every share, as the person sheet reads them.
  static List<ShareRecord> get records => <ShareRecord>[
    _share(movie, rahul, 600, const CalendarDate(2026, 10, 18), 5, 'Movie'),
    _share(cab, rahul, 300, const CalendarDate(2026, 10, 22), 2, 'Cab'),
    _share(dinner, rahul, 600, const CalendarDate(2026, 10, 26), 1, 'Dinner'),
    _share(groceries, amit, 600, const CalendarDate(2026, 10, 20), 1, 'Groceries'),
    _share(dinner, amit, 600, const CalendarDate(2026, 10, 26), 1, 'Dinner'),
    _share(dinner, priya, 600, const CalendarDate(2026, 10, 26), 1, 'Dinner'),
  ];

  static Entry _entry(int id, int paid, CalendarDate date, int categoryId, String note) => Entry(
    id: id,
    amount: Money.fromMajor(paid),
    kind: EntryKind.spent,
    categoryId: categoryId,
    date: date,
    note: note,
    createdAt: DateTime(date.year, date.month, date.day, 20),
  );

  static ShareRecord _share(int entryId, Person person, int rupees, CalendarDate date, int categoryId, String note) =>
      ShareRecord(
        entryId: entryId,
        personId: person.id,
        amount: Money.fromMajor(rupees),
        date: date,
        categoryId: categoryId,
        note: note,
      );
}
