import '../../../core/errors/failure.dart';
import '../entities/category.dart';

/// An amount of ₹0, a negative amount or more than 9 digits (SPEC BR-10).
final class InvalidAmountFailure extends Failure {
  const InvalidAmountFailure(super.message);
}

/// An entry dated after today (SPEC BR-10).
final class FutureDateFailure extends Failure {
  const FutureDateFailure(super.message);
}

/// A note longer than 80 characters after trimming (SPEC BR-10).
final class NoteTooLongFailure extends Failure {
  const NoteTooLongFailure(super.message);
}

/// An edit, delete or restore named an entry id that doesn't exist (or already exists, for restore).
final class EntryNotFoundFailure extends Failure {
  const EntryNotFoundFailure(super.message);
}

/// An edit, delete or restore named a recurring rule that doesn't exist or is no longer active.
final class RuleNotFoundFailure extends Failure {
  const RuleNotFoundFailure(super.message);
}

/// A bill name that is blank or longer than `BillValidator.maxLabelLength` after trimming.
final class InvalidBillNameFailure extends Failure {
  const InvalidBillNameFailure(super.message);
}

/// A *Put in extra* larger than what is left for the cycle (D120); saving must never make it over.
final class PutInTooMuchFailure extends Failure {
  const PutInTooMuchFailure() : super('More than is left this cycle');
}

/// A category name that is blank, longer than `OwnCategories.maxNameLength` after trimming, or
/// the export name of a hidden system category (SPEC BR-11).
final class InvalidCategoryNameFailure extends Failure {
  const InvalidCategoryNameFailure(super.message);
}

/// A rename to a name another category of the same kind already has, shown or hidden (BR-11).
final class CategoryNameTakenFailure extends Failure {
  const CategoryNameTakenFailure(super.message);
}

/// Adding or bringing back a category of the user's own when `OwnCategories.max` are shown (D138, D243).
final class OwnCategoryLimitFailure extends Failure {
  const OwnCategoryLimitFailure() : super('${OwnCategories.max} of your own is the most');
}

/// *Fix it* found that the gap is no longer the one the user saw (midnight passed, a bill posted, an
/// entry was added while the sheet was open), so nothing was written (BR-18 *Stale write*, E84).
final class FixStaleFailure extends Failure {
  const FixStaleFailure() : super('The gap changed since it was shown');
}

/// *Fix it* found nothing to fix: the typed figure equals or is close to what hisaab holds (E72, E73).
final class FixNothingToFixFailure extends Failure {
  const FixNothingToFixFailure() : super('Nothing to fix');
}

/// A *Used* amount larger than the whole rupees set aside in its saving, or any amount from a
/// saving with less than ₹1 set aside (BR-19).
final class UsedTooMuchFailure extends Failure {
  const UsedTooMuchFailure() : super('More than is set aside');
}

/// A person's name that is blank or longer than 20 characters after trimming (SPEC BR-25).
final class InvalidNameFailure extends Failure {
  const InvalidNameFailure(super.message);
}

/// A rename to a name another person already has, ignoring case (SPEC BR-25, E199).
final class PersonNameTakenFailure extends Failure {
  const PersonNameTakenFailure() : super('Someone else has that name');
}

/// A split asked of an entry that can't be split: not *Spent*, posted by a bill, or a *Not logged*
/// fix (SPEC BR-25, spec 4.1).
final class NotSplittableFailure extends Failure {
  const NotSplittableFailure() : super('Only typed spending can be split');
}

/// Shares that break the split rules: more than 9 people, a share under ₹1, or shares adding up to
/// more than was paid (SPEC BR-25, spec 4.1).
final class InvalidSplitFailure extends Failure {
  const InvalidSplitFailure(super.message);
}
