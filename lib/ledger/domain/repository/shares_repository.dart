import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../entities/entry_share.dart';
import '../entities/payback.dart';
import '../entities/person.dart';
import '../entities/share_record.dart';

/// The people an expense is split with, the entries' shares and the paybacks (SPEC BR-25). Every
/// write emits on `LedgerRepository.changes`; a failed write emits nothing.
abstract interface class SharesRepository {
  /// Every person, most recently used first.
  ///
  /// Returns [Right] with the people (possibly empty), or [Left] with `DatabaseFailure`.
  TaskEither<Failure, List<Person>> people();

  /// The person called [name] (trimmed, matched ignoring case), added when new; either way
  /// `last_used_at` is stamped now.
  ///
  /// Returns [Right] with the person, or [Left] with `InvalidNameFailure` for a blank name or one
  /// over 20 characters, or `DatabaseFailure`.
  TaskEither<Failure, Person> personNamed(String name);

  /// Renames person [id] to [name] (trimmed); `last_used_at` is kept.
  ///
  /// Returns [Right] with [unit], or [Left] with `InvalidNameFailure` for a blank name or one over
  /// 20 characters, `PersonNameTakenFailure` when another person has it ignoring case (nothing
  /// written), or `DatabaseFailure`.
  TaskEither<Failure, Unit> renamePerson(int id, String name);

  /// Replaces all of entry [entryId]'s shares with [shares] in one transaction and stamps the
  /// people's `last_used_at`; an empty list clears the split.
  ///
  /// Returns [Right] with [unit], or [Left] with `DatabaseFailure` (nothing written).
  TaskEither<Failure, Unit> setShares(int entryId, List<EntryShare> shares);

  /// Every share joined with its entry's date, category and note.
  ///
  /// A share whose entry row is gone is not returned (inner join). Returns [Right] with the
  /// records, or [Left] with `DatabaseFailure` or `InvalidDataFailure`.
  TaskEither<Failure, List<ShareRecord>> shareRecords();

  /// Every payback, oldest first.
  ///
  /// Returns [Right] with the paybacks, or [Left] with `DatabaseFailure` or `InvalidDataFailure`.
  TaskEither<Failure, List<Payback>> paybacks();

  /// Records that [personId] paid back [amount] on [date].
  ///
  /// Returns [Right] with the new payback, or [Left] with `DatabaseFailure`.
  TaskEither<Failure, Payback> addPayback(int personId, Money amount, CalendarDate date);

  /// Deletes payback [id]; a missing id is not an error.
  ///
  /// Returns [Right] with [unit], or [Left] with `DatabaseFailure`.
  TaskEither<Failure, Unit> deletePayback(int id);

  /// Sets each named share's amount, deleting the row when it is 0 and adding it back when it was
  /// deleted (Undo of *Won't pay*), in one transaction. Only
  /// people whose amount stays above 0 get `last_used_at` stamped.
  ///
  /// Returns [Right] with [unit], or [Left] with `DatabaseFailure` (nothing written).
  TaskEither<Failure, Unit> setShareAmounts(List<({int entryId, int personId, Money amount})> changes);
}
