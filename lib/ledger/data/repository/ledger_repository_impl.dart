import 'dart:async';

import 'package:fpdart/fpdart.dart';

import '../../../core/db/db_row.dart';
import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/clock.dart';
import '../../domain/entities/entry.dart';
import '../../domain/entities/entry_draft.dart';
import '../../domain/entities/entry_share.dart';
import '../../domain/entities/paid_back.dart';
import '../../domain/entities/saved_total.dart';
import '../../domain/entities/saving_totals.dart';
import '../../domain/failures/ledger_failures.dart';
import '../../domain/repository/ledger_repository.dart';
import '../datasource/entries_local_data_source.dart';
import '../mapper/entry_mapper.dart';
import '../model/entry_model.dart';

/// [LedgerRepository] over sqflite; owns the [changes] stream, closed by [dispose].
final class LedgerRepositoryImpl implements LedgerRepository {
  LedgerRepositoryImpl({required this._entries, required this._clock});

  final EntriesLocalDataSource _entries;
  final Clock _clock;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  /// Emits on [changes]; the shares repository calls this after each of its writes.
  void notifyChanged() => _changes.add(null);

  @override
  TaskEither<Failure, List<Entry>> entriesBetween(
    CalendarDate from,
    CalendarDate to,
  ) => dbTask(() async {
    final List<EntryModel> models = await _entries.between(from.toIso(), to.toIso());
    return (models, await _sharesByEntry(models.map((EntryModel m) => m.id).nonNulls.toList()));
  }).chainEither(
    ((List<EntryModel>, Map<int, List<EntryShare>>) read) =>
        read.$1.traverseEither((EntryModel m) => EntryMapper.toEntity(m, shares: read.$2[m.id] ?? const <EntryShare>[])),
  );

  @override
  TaskEither<Failure, List<PaidBack>> paidBackBetween(CalendarDate from, CalendarDate to) =>
      dbTask(() => _entries.paybacksBetween(from.toIso(), to.toIso())).chainEither(
        (List<({String date, int amountMinor})> rows) => rows.traverseEither(
          (({String date, int amountMinor}) row) => CalendarDate.parse(row.date).map((CalendarDate date) => PaidBack(date: date, amount: Money(row.amountMinor))),
        ),
      );

  @override
  TaskEither<Failure, Entry> byId(int id) => _found(id);

  @override
  TaskEither<Failure, Entry> add(EntryDraft draft) => dbTask(
    () => _entries.insert(EntryMapper.toModel(draft, createdAt: _clock.now())),
  ).flatMap(_found).map(_notify);

  @override
  TaskEither<Failure, Entry> addForRule(
    EntryDraft draft, {
    required int recurringId,
  }) => dbTask(
    () => _entries.insert(
      EntryMapper.toModel(
        draft,
        createdAt: _clock.now(),
        recurringId: recurringId,
      ),
    ),
  ).flatMap(_found).map(_notify);

  @override
  TaskEither<Failure, Entry> addForSaving(
    EntryDraft draft, {
    required int savingId,
  }) => dbTask(
    () => _entries.insert(
      EntryMapper.toModel(draft, createdAt: _clock.now(), savingId: savingId),
    ),
  ).flatMap(_found).map(_notify);

  @override
  TaskEither<Failure, Entry> replace(int id, EntryDraft draft) =>
      _found(id)
          .flatMap(
            (Entry current) => dbTask(
              () => _entries.update(
                id,
                EntryMapper.toModel(
                  draft,
                  createdAt: current.createdAt,
                  id: id,
                  recurringId: current.recurringId,
                  savingId: current.savingId,
                ),
              ),
            ),
          )
          .flatMap((int _) => _found(id))
          .map(_notify);

  @override
  TaskEither<Failure, Entry> delete(int id) => _found(id)
      .flatMap(
        (Entry entry) =>
            dbTask(() => _entries.delete(id)).map((int _) => entry),
      )
      .map(_notify);

  @override
  TaskEither<Failure, Entry> restore(Entry entry) => dbTask(
    () => _entries.insertWithShares(
      EntryMapper.toModel(
        entry.draft,
        createdAt: entry.createdAt,
        id: entry.id,
        recurringId: entry.recurringId,
        savingId: entry.savingId,
      ),
      <({int personId, int amountMinor})>[
        for (final EntryShare share in entry.shares) (personId: share.personId, amountMinor: share.amount.amountMinor),
      ],
    ),
  ).flatMap(_found).map(_notify);

  @override
  TaskEither<Failure, Option<CalendarDate>> firstLoggedOn() =>
      dbTask(_entries.firstCreatedAt).chainEither(
        (String? text) => Option<String>.fromNullable(text).match(
          () => Either<Failure, Option<CalendarDate>>.right(
            const Option<CalendarDate>.none(),
          ),
          (String createdAt) => _dayOf(createdAt).map(Option<CalendarDate>.of),
        ),
      );

  @override
  TaskEither<Failure, Option<SavedTotal>> savedTotal() =>
      dbTask(_entries.savedTotal).chainEither(
        (({int totalMinor, String? firstDate}) row) =>
            Option<String>.fromNullable(row.firstDate).match(
              () => Either<Failure, Option<SavedTotal>>.right(
                const Option<SavedTotal>.none(),
              ),
              (String first) => CalendarDate.parse(first).map(
                (CalendarDate since) => Option<SavedTotal>.of(
                  SavedTotal(total: Money(row.totalMinor), since: since),
                ),
              ),
            ),
      );

  @override
  TaskEither<Failure, bool> anyGot() => dbTask(_entries.anyGot);

  @override
  TaskEither<Failure, Money> balanceBetween(CalendarDate from, CalendarDate before) => before.isAfter(from)
      ? dbTask(() async => Money(await _entries.balanceMinorBetween(from.toIso(), before.toIso())))
      : TaskEither<Failure, Money>.right(Money.zero);

  @override
  TaskEither<Failure, SavingTotals>
  savingTotals() => dbTask(_entries.savingTotals).map(
    (({Map<int, int> putInMinor, Map<int, int> usedMinor, bool anyUse}) rows) =>
        SavingTotals(
          bySaving: <int, ({Money putIn, Money used})>{
            for (final int id in <int>{
              ...rows.putInMinor.keys,
              ...rows.usedMinor.keys,
            })
              id: (
                putIn: Money(rows.putInMinor[id] ?? 0),
                used: Money(rows.usedMinor[id] ?? 0),
              ),
          },
          anyUse: rows.anyUse,
        ),
  );

  /// Closes [changes]; call when the app's composition root is torn down.
  Future<void> dispose() => _changes.close();

  static Either<Failure, CalendarDate> _dayOf(String createdAt) =>
      Option<DateTime>.fromNullable(DateTime.tryParse(createdAt))
          .map(CalendarDate.fromDateTime)
          .toEither<Failure>(
            () => InvalidDataFailure('Bad created_at "$createdAt"'),
          );

  /// The shares of [entryIds], grouped by entry, from one query.
  Future<Map<int, List<EntryShare>>> _sharesByEntry(List<int> entryIds) async {
    final Map<int, List<EntryShare>> byEntry = <int, List<EntryShare>>{};
    for (final ({int entryId, int personId, int amountMinor}) row in await _entries.sharesFor(entryIds)) {
      byEntry.putIfAbsent(row.entryId, () => <EntryShare>[]).add(EntryShare(personId: row.personId, amount: Money(row.amountMinor)));
    }
    return byEntry;
  }

  TaskEither<Failure, (EntryModel, List<EntryShare>)> _existing(int id) =>
      dbTask(() async {
        final EntryModel? model = await _entries.byId(id);
        return (model, model == null ? const <EntryShare>[] : (await _sharesByEntry(<int>[id]))[id] ?? const <EntryShare>[]);
      }).chainEither(
        ((EntryModel?, List<EntryShare>) read) =>
            Option<EntryModel>.fromNullable(read.$1)
                .map((EntryModel model) => (model, read.$2))
                .toEither<Failure>(() => EntryNotFoundFailure('No entry $id')),
      );

  TaskEither<Failure, Entry> _found(int id) =>
      _existing(id).chainEither(((EntryModel, List<EntryShare>) read) => EntryMapper.toEntity(read.$1, shares: read.$2));

  Entry _notify(Entry entry) {
    _changes.add(null);
    return entry;
  }
}
