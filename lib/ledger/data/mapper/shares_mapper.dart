import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../../domain/entities/payback.dart';
import '../../domain/entities/person.dart';
import '../../domain/entities/share_record.dart';
import '../datasource/shares_local_data_source.dart';

/// Converts the shares data source's rows into entities.
abstract final class SharesMapper {
  /// Returns [Right] with the person, or [Left] with `InvalidDataFailure` for a bad `last_used_at`.
  static Either<Failure, Person> person(PersonRow row) => _instant(row.lastUsedAt).map(
    (DateTime at) => Person(id: row.id, name: row.name, lastUsedAt: at),
  );

  /// Returns [Right] with the payback, or [Left] with `InvalidDataFailure` for a bad date.
  static Either<Failure, Payback> payback(PaybackRow row) => _day(row.date).map(
    (DateTime date) => Payback(id: row.id, personId: row.personId, amount: Money(row.amountMinor), date: date),
  );

  /// Returns [Right] with the record, or [Left] with `InvalidDataFailure` for a bad date.
  static Either<Failure, ShareRecord> record(ShareRecordRow row) => _day(row.date).map(
    (DateTime date) => ShareRecord(
      entryId: row.entryId,
      personId: row.personId,
      amount: Money(row.amountMinor),
      date: date,
      categoryId: row.categoryId,
      note: row.note,
    ),
  );

  static Either<Failure, DateTime> _day(String iso) =>
      CalendarDate.parse(iso).map((CalendarDate d) => DateTime(d.year, d.month, d.day));

  static Either<Failure, DateTime> _instant(String text) => Option<DateTime>.fromNullable(DateTime.tryParse(text))
      .toEither<Failure>(() => InvalidDataFailure('Bad last_used_at "$text"'));
}
