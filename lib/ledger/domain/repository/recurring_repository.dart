import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../entities/bill_skip.dart';
import '../entities/ledger_setup.dart';
import '../entities/recurring_draft.dart';
import '../entities/recurring_posting.dart';
import '../entities/recurring_rule.dart';

/// Recurring rules and the engine's writes (SPEC BR-9). Rule edits ([add], [update],
/// [setActive]) emit on [changes]; the engine's posts don't.
abstract interface class RecurringRepository {
  /// Loads the active rules.
  ///
  /// Returns [Right] with the rules (possibly empty), or [Left] with `DatabaseFailure`.
  TaskEither<Failure, List<RecurringRule>> activeRules();

  /// Posts [posting] in one transaction: inserts each occurrence (leaving out any already posted
  /// or skipped for that rule and date) and moves each rule's `next_due`.
  ///
  /// Returns [Right] with the number of entries actually inserted, or [Left] with
  /// `DatabaseFailure`, in which case nothing was written.
  TaskEither<Failure, int> post(RecurringPosting posting);

  /// Replaces all rules and entries with [setup], and clears the people, shares and paybacks, in one
  /// transaction (onboarding only).
  ///
  /// Safe to repeat after a failure. Returns [Right] with [unit], or [Left] with `DatabaseFailure`.
  TaskEither<Failure, Unit> startFresh(LedgerSetup setup);

  /// Saves a new active rule from [draft].
  ///
  /// Returns [Right] with the rule and its new id, or [Left] with `DatabaseFailure`.
  TaskEither<Failure, RecurringRule> add(RecurringDraft draft);

  /// Overwrites the active rule with [rule]'s id. Entries it already posted are not touched.
  ///
  /// Returns [Right] with [rule], [Left] with `RuleNotFoundFailure` when no active rule has that
  /// id, or `DatabaseFailure`.
  TaskEither<Failure, RecurringRule> update(RecurringRule rule);

  /// Marks the active saving [id] as having reached [target] [on] that day (BR-23, AC-R2), writing
  /// only `target_reached_for` and `target_reached_on`, so an edit made since Home read the rule is
  /// kept. Emits on [changes].
  ///
  /// Returns [Right] with [unit], [Left] with `RuleNotFoundFailure` when no active rule has that
  /// id, or `DatabaseFailure`.
  TaskEither<Failure, Unit> markTargetReached(
    int id,
    Money target,
    CalendarDate on,
  );

  /// Stops (`active: false`) or resumes rule [id]; a stopped rule posts nothing but its past
  /// entries stay.
  ///
  /// Returns [Right] with [unit], [Left] with `RuleNotFoundFailure` when [id] doesn't exist, or
  /// `DatabaseFailure`.
  TaskEither<Failure, Unit> setActive(int id, {required bool active});

  /// Deletes every entry rule [id] posted on or after [since] and stops the rule, in one
  /// transaction, so a failure leaves both untouched (Undo of *Start saving*, E164). Earlier
  /// entries stay. Emits on [changes] once.
  ///
  /// Returns [Right] with [unit], [Left] with `RuleNotFoundFailure` when [id] doesn't exist, or
  /// `DatabaseFailure`.
  TaskEither<Failure, Unit> removeWithPostedEntries(int id, {required CalendarDate since});

  /// Records [skip]: that occurrence didn't go out, so it no longer waits (D123). A repeat is
  /// harmless. Emits on [changes].
  ///
  /// Returns [Right] with [unit], or [Left] with `DatabaseFailure`.
  TaskEither<Failure, Unit> skip(BillSkip skip);

  /// Removes [skip], so the occurrence waits again (Undo). Emits on [changes].
  ///
  /// Returns [Right] with [unit], or [Left] with `DatabaseFailure`.
  TaskEither<Failure, Unit> unskip(BillSkip skip);

  /// Loads the skips dated [from] to [to] inclusive, by date then rule.
  ///
  /// Returns [Right] with the skips (possibly empty), or [Left] with `DatabaseFailure` or
  /// `InvalidDataFailure` for a bad stored date.
  TaskEither<Failure, List<BillSkip>> skipsBetween(CalendarDate from, CalendarDate to);

  /// Emits once after each successful [add], [update], [markTargetReached], [setActive], [removeWithPostedEntries], [skip] or
  /// [unskip]; never errors.
  Stream<void> get changes;
}
