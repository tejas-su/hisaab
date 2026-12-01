import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:hisaab/core/errors/failure.dart';
import 'package:hisaab/core/money/money.dart';
import 'package:hisaab/core/time/calendar_date.dart';
import 'package:hisaab/ledger/domain/entities/entry.dart';
import 'package:hisaab/ledger/domain/entities/entry_share.dart';
import 'package:hisaab/ledger/domain/entities/paid_back.dart';
import 'package:hisaab/ledger/domain/entities/payback.dart';
import 'package:hisaab/ledger/domain/entities/person.dart';
import 'package:hisaab/ledger/domain/entities/share_record.dart';
import 'package:hisaab/ledger/domain/failures/ledger_failures.dart';
import 'package:hisaab/ledger/domain/repository/shares_repository.dart';

import 'fake_ledger_repository.dart';

/// An in-memory [SharesRepository]; set [failure] to make every call fail with it.
///
/// Writes change [records] and [paybackRows]. Given a [ledger], they also change what it reads, as the
/// shared tables do: shares land on its entries and paybacks in its [FakeLedgerRepository.paidBack],
/// and every write tells its [FakeLedgerRepository.changes] listeners, as `onChanged` does.
final class FakeSharesRepository implements SharesRepository {
  FakeSharesRepository({List<Person> people = const <Person>[], this.now, this.ledger})
    : stored = <Person>[...people],
      // why: as AUTOINCREMENT, a new person never takes a seeded person's id.
      _nextPersonId = people.fold(0, (int top, Person p) => p.id > top ? p.id : top) + 1;

  /// The ledger whose entries and paybacks mirror this repository's writes; none when null.
  final FakeLedgerRepository? ledger;

  /// The people, as stored (most recently used last; [people] sorts them).
  final List<Person> stored;

  /// The records [shareRecords] returns.
  final List<ShareRecord> records = <ShareRecord>[];

  /// The paybacks [paybacks] returns.
  final List<Payback> paybackRows = <Payback>[];

  /// The instant stamped on people; a fixed default when null.
  DateTime? now;

  Failure? failure;

  /// When set, the next [people] reads the people now but answers only once it completes, so a
  /// test can land a stale read late.
  Completer<void>? nextPeopleGate;

  /// When set, [setShares] waits for it before writing, so a test can overlap two saves.
  Completer<void>? setSharesGate;

  /// When set, [addPayback] waits for it before writing, so a test can overlap two *Got it back* saves.
  Completer<void>? addPaybackGate;

  /// Every `(entryId, shares)` passed to [setShares], in order.
  final List<(int, List<EntryShare>)> setSharesCalls = <(int, List<EntryShare>)>[];

  /// Every list passed to [setShareAmounts], in order.
  final List<List<({int entryId, int personId, Money amount})>> setShareAmountsCalls =
      <List<({int entryId, int personId, Money amount})>>[];

  /// When set, [renamePerson] waits for it before writing, so a test can overlap two renames.
  Completer<void>? renamePersonGate;

  /// Every `(id, name)` passed to [renamePerson] that reached the store, in order.
  final List<(int, String)> renamePersonCalls = <(int, String)>[];

  /// Every name passed to [personNamed], as given.
  final List<String> personNamedCalls = <String>[];

  /// Every id passed to [deletePayback], in order.
  final List<int> deletedPaybacks = <int>[];

  int _nextId = 1;
  int _nextPersonId;

  DateTime get _stamp => now ?? DateTime(2026, 1, 1);

  TaskEither<Failure, T> _run<T>(T Function() action) {
    final Failure? current = failure;
    return current != null ? TaskEither<Failure, T>.left(current) : TaskEither<Failure, T>.right(action());
  }

  @override
  TaskEither<Failure, List<Person>> people() {
    final TaskEither<Failure, List<Person>> now = _run(
      () => <Person>[...stored]..sort((Person a, Person b) => b.lastUsedAt.compareTo(a.lastUsedAt)),
    );
    final Completer<void>? gate = nextPeopleGate;
    nextPeopleGate = null;
    return gate == null
        ? now
        : TaskEither<Failure, List<Person>>(() async {
            await gate.future;
            return now.run();
          });
  }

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
          ? Person(id: _nextPersonId++, name: trimmed, lastUsedAt: _stamp)
          : Person(id: stored[index].id, name: stored[index].name, lastUsedAt: _stamp);
      index < 0 ? stored.add(person) : stored[index] = person;
      ledger?.notifyChanged();
      return person;
    });
  }

  @override
  TaskEither<Failure, Unit> renamePerson(int id, String name) {
    final Completer<void>? gate = renamePersonGate;
    return gate == null
        ? _renamePerson(id, name)
        : TaskEither<Failure, Unit>(() async {
            await gate.future;
            return _renamePerson(id, name).run();
          });
  }

  TaskEither<Failure, Unit> _renamePerson(int id, String name) {
    renamePersonCalls.add((id, name));
    final String trimmed = name.trim();
    if (failure == null && (trimmed.isEmpty || trimmed.length > 20)) {
      return TaskEither<Failure, Unit>.left(const InvalidNameFailure('A name is 1 to 20 characters'));
    }
    if (failure == null && stored.any((Person p) => p.id != id && p.name.toLowerCase() == trimmed.toLowerCase())) {
      return TaskEither<Failure, Unit>.left(const PersonNameTakenFailure());
    }
    return _run(() {
      final int index = stored.indexWhere((Person p) => p.id == id);
      stored[index] = Person(id: id, name: trimmed, lastUsedAt: stored[index].lastUsedAt);
      ledger?.notifyChanged();
      return unit;
    });
  }

  @override
  TaskEither<Failure, Unit> setShares(int entryId, List<EntryShare> shares) {
    final Completer<void>? gate = setSharesGate;
    return gate == null
        ? _setShares(entryId, shares)
        : TaskEither<Failure, Unit>(() async {
            await gate.future;
            return _setShares(entryId, shares).run();
          });
  }

  TaskEither<Failure, Unit> _setShares(int entryId, List<EntryShare> shares) => _run(() {
    setSharesCalls.add((entryId, shares));
    final ShareRecord? facts = _factsOf(entryId);
    records.removeWhere((ShareRecord r) => r.entryId == entryId);
    if (facts != null) {
      records.addAll(shares.map((EntryShare s) => _record(facts, s.personId, s.amount)));
    }
    _mirrorShares(entryId);
    ledger?.notifyChanged();
    return unit;
  });

  @override
  TaskEither<Failure, List<ShareRecord>> shareRecords() => _run(() => <ShareRecord>[...records]);

  @override
  TaskEither<Failure, List<Payback>> paybacks() => _run(() => <Payback>[...paybackRows]);

  @override
  TaskEither<Failure, Payback> addPayback(int personId, Money amount, CalendarDate date) {
    final Completer<void>? gate = addPaybackGate;
    return gate == null
        ? _addPayback(personId, amount, date)
        : TaskEither<Failure, Payback>(() async {
            await gate.future;
            return _addPayback(personId, amount, date).run();
          });
  }

  TaskEither<Failure, Payback> _addPayback(int personId, Money amount, CalendarDate date) => _run(() {
    final Payback payback = Payback(id: _nextId++, personId: personId, amount: amount, date: date);
    paybackRows.add(payback);
    ledger?.paidBack.add(PaidBack(date: date, amount: amount));
    ledger?.notifyChanged();
    return payback;
  });

  @override
  TaskEither<Failure, Unit> deletePayback(int id) => _run(() {
    deletedPaybacks.add(id);
    final Payback? gone = paybackRows.where((Payback p) => p.id == id).firstOrNull;
    paybackRows.removeWhere((Payback p) => p.id == id);
    if (gone != null) {
      ledger?.paidBack.remove(PaidBack(date: gone.date, amount: gone.amount));
    }
    ledger?.notifyChanged();
    return unit;
  });

  @override
  TaskEither<Failure, Unit> setShareAmounts(List<({int entryId, int personId, Money amount})> changes) => _run(() {
    setShareAmountsCalls.add(changes);
    for (final ({int entryId, int personId, Money amount}) change in changes) {
      _setShareAmount(change.entryId, change.personId, change.amount);
    }
    ledger?.notifyChanged();
    return unit;
  });

  void _setShareAmount(int entryId, int personId, Money amount) {
    final ShareRecord? facts = _factsOf(entryId);
    final int index = records.indexWhere((ShareRecord r) => r.entryId == entryId && r.personId == personId);
    if (amount.isZero) {
      records.removeWhere((ShareRecord r) => r.entryId == entryId && r.personId == personId);
    } else if (index >= 0) {
      records[index] = _record(records[index], personId, amount);
    } else if (facts != null) {
      records.add(_record(facts, personId, amount));
    }
    _mirrorShares(entryId);
  }

  /// The entry facts a new record of [entryId] carries: from the linked ledger, else another record.
  ShareRecord? _factsOf(int entryId) {
    final Entry? entry = ledger?.entries.where((Entry e) => e.id == entryId).firstOrNull;
    if (entry != null) {
      return ShareRecord(
        entryId: entryId,
        personId: 0,
        amount: Money.zero,
        date: entry.date,
        categoryId: entry.categoryId,
        note: entry.note,
      );
    }
    return records.where((ShareRecord r) => r.entryId == entryId).firstOrNull;
  }

  static ShareRecord _record(ShareRecord facts, int personId, Money amount) => ShareRecord(
    entryId: facts.entryId,
    personId: personId,
    amount: amount,
    date: facts.date,
    categoryId: facts.categoryId,
    note: facts.note,
  );

  void _mirrorShares(int entryId) {
    final List<Entry>? entries = ledger?.entries;
    final int index = entries?.indexWhere((Entry e) => e.id == entryId) ?? -1;
    if (entries == null || index < 0) {
      return;
    }
    entries[index] = entries[index].withShares(
      records
          .where((ShareRecord r) => r.entryId == entryId)
          .map((ShareRecord r) => EntryShare(personId: r.personId, amount: r.amount))
          .toList(),
    );
  }
}
