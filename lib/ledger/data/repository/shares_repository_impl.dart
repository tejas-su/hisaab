import 'package:fpdart/fpdart.dart';

import '../../../core/db/db_row.dart';
import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/clock.dart';
import '../../domain/entities/entry_share.dart';
import '../../domain/entities/payback.dart';
import '../../domain/entities/person.dart';
import '../../domain/entities/share_record.dart';
import '../../domain/failures/ledger_failures.dart';
import '../../domain/repository/shares_repository.dart';
import '../datasource/shares_local_data_source.dart';
import '../mapper/shares_mapper.dart';

/// [SharesRepository] over sqflite; every successful write calls [onChanged].
final class SharesRepositoryImpl implements SharesRepository {
  SharesRepositoryImpl({required this._source, required this._clock, required this._onChanged});

  /// The longest a person's name may be after trimming (the table's CHECK too).
  static const int maxNameLength = 20;

  final SharesLocalDataSource _source;
  final Clock _clock;
  final void Function() _onChanged;

  String get _now => _clock.now().toIso8601String();

  Unit _notify(Unit unit) {
    _onChanged();
    return unit;
  }

  @override
  TaskEither<Failure, List<Person>> people() =>
      dbTask(_source.people).chainEither((List<PersonRow> rows) => rows.traverseEither(SharesMapper.person));

  static TaskEither<Failure, String> _validName(String name) {
    final String trimmed = name.trim();
    return trimmed.isEmpty || trimmed.length > maxNameLength
        ? TaskEither<Failure, String>.left(const InvalidNameFailure('A name is 1 to 20 characters'))
        : TaskEither<Failure, String>.right(trimmed);
  }

  @override
  TaskEither<Failure, Person> personNamed(String name) => _validName(name)
      .flatMap((String trimmed) => dbTask(() => _source.personNamed(trimmed, _now)))
      .chainEither(SharesMapper.person)
      .map((Person person) {
        _onChanged();
        return person;
      });

  @override
  TaskEither<Failure, Unit> renamePerson(int id, String name) => _validName(name)
      .flatMap((String trimmed) => dbTask(() => _source.renamePerson(id, trimmed)))
      .flatMap(
        (bool renamed) => renamed
            ? TaskEither<Failure, Unit>.right(_notify(unit))
            : TaskEither<Failure, Unit>.left(const PersonNameTakenFailure()),
      );

  @override
  TaskEither<Failure, Unit> setShares(int entryId, List<EntryShare> shares) => dbTask(
    () => _source.setShares(entryId, <({int personId, int amountMinor})>[
      for (final EntryShare s in shares) (personId: s.personId, amountMinor: s.amount.amountMinor),
    ], _now),
  ).map((_) => _notify(unit));

  @override
  TaskEither<Failure, List<ShareRecord>> shareRecords() =>
      dbTask(_source.shareRecords).chainEither((List<ShareRecordRow> rows) => rows.traverseEither(SharesMapper.record));

  @override
  TaskEither<Failure, List<Payback>> paybacks() =>
      dbTask(_source.paybacks).chainEither((List<PaybackRow> rows) => rows.traverseEither(SharesMapper.payback));

  @override
  TaskEither<Failure, Payback> addPayback(int personId, Money amount, CalendarDate date) =>
      dbTask(() => _source.insertPayback(personId, amount.amountMinor, date.toIso(), _now)).map((int id) {
        _onChanged();
        return Payback(id: id, personId: personId, amount: amount, date: date);
      });

  @override
  TaskEither<Failure, Unit> deletePayback(int id) =>
      dbTask(() => _source.deletePayback(id)).map((_) => _notify(unit));

  @override
  TaskEither<Failure, Unit> setShareAmounts(List<({int entryId, int personId, Money amount})> changes) => dbTask(
    () => _source.setShareAmounts(<({int entryId, int personId, int amountMinor})>[
      for (final ({int entryId, int personId, Money amount}) c in changes)
        (entryId: c.entryId, personId: c.personId, amountMinor: c.amount.amountMinor),
    ], _now),
  ).map((_) => _notify(unit));
}
