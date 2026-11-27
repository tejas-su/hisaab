import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/domain/entities/entry_share.dart';
import 'package:hisaab/ledger/domain/entities/payback.dart';
import 'package:hisaab/ledger/domain/entities/person.dart';
import 'package:hisaab/ledger/domain/entities/share_record.dart';
import 'package:hisaab/ledger/domain/failures/ledger_failures.dart';
import 'package:hisaab/ledger/domain/repository/shares_repository.dart';

/// An in-memory [SharesRepository]; set [failure] to make every call fail with it.
final class FakeSharesRepository implements SharesRepository {
  FakeSharesRepository({List<Person> people = const <Person>[], this.now})
    : stored = <Person>[...people];

  /// The people, as stored (most recently used last; [people] sorts them).
  final List<Person> stored;

  /// The records [shareRecords] returns.
  final List<ShareRecord> records = <ShareRecord>[];

  /// The paybacks [paybacks] returns.
  final List<Payback> paybackRows = <Payback>[];

  /// The instant stamped on people; a fixed default when null.
  DateTime? now;

  Failure? failure;

  /// Every `(entryId, shares)` passed to [setShares], in order.
  final List<(int, List<EntryShare>)> setSharesCalls = <(int, List<EntryShare>)>[];

  /// Every list passed to [setShareAmounts], in order.
  final List<List<({int entryId, int personId, Money amount})>> setShareAmountsCalls =
      <List<({int entryId, int personId, Money amount})>>[];

  /// Every name passed to [personNamed], as given.
  final List<String> personNamedCalls = <String>[];

  /// Every id passed to [deletePayback], in order.
  final List<int> deletedPaybacks = <int>[];

  int _nextId = 1;

  DateTime get _stamp => now ?? DateTime(2026, 1, 1);

  TaskEither<Failure, T> _run<T>(T Function() action) {
    final Failure? current = failure;
    return current != null ? TaskEither<Failure, T>.left(current) : TaskEither<Failure, T>.right(action());
  }

  @override
  TaskEither<Failure, List<Person>> people() => _run(
    () => <Person>[...stored]..sort((Person a, Person b) => b.lastUsedAt.compareTo(a.lastUsedAt)),
  );

  @override
  TaskEither<Failure, Person> personNamed(String name) {
    personNamedCalls.add(name);
    final String trimmed = name.trim();
    if (failure == null && (trimmed.isEmpty || trimmed.length > 20)) {
      return TaskEither<Failure, Person>.left(const InvalidNameFailure('A name is 1 to 20 characters'));
    }
    return _run(() {
      final int index = stored.indexWhere((Person p) => p.name.toLowerCase() == trimmed.toLowerCase());
      final Person person = index < 0
          ? Person(id: _nextId++, name: trimmed, lastUsedAt: _stamp)
          : Person(id: stored[index].id, name: stored[index].name, lastUsedAt: _stamp);
      index < 0 ? stored.add(person) : stored[index] = person;
      return person;
    });
  }

  @override
  TaskEither<Failure, Unit> setShares(int entryId, List<EntryShare> shares) => _run(() {
    setSharesCalls.add((entryId, shares));
    return unit;
  });

  @override
  TaskEither<Failure, List<ShareRecord>> shareRecords() => _run(() => <ShareRecord>[...records]);

  @override
  TaskEither<Failure, List<Payback>> paybacks() => _run(() => <Payback>[...paybackRows]);

  @override
  TaskEither<Failure, Payback> addPayback(int personId, Money amount, CalendarDate date) => _run(() {
    final Payback payback = Payback(
      id: _nextId++,
      personId: personId,
      amount: amount,
      date: DateTime(date.year, date.month, date.day),
    );
    paybackRows.add(payback);
    return payback;
  });

  @override
  TaskEither<Failure, Unit> deletePayback(int id) => _run(() {
    deletedPaybacks.add(id);
    paybackRows.removeWhere((Payback p) => p.id == id);
    return unit;
  });

  @override
  TaskEither<Failure, Unit> setShareAmounts(List<({int entryId, int personId, Money amount})> changes) => _run(() {
    setShareAmountsCalls.add(changes);
    return unit;
  });
}
