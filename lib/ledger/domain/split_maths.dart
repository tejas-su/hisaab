import 'package:fpdart/fpdart.dart';

import '../../core/money/money.dart';
import 'entities/entry_share.dart';

/// Splitting an amount the user paid between them and the people they paid for (BR-25).
abstract final class SplitMaths {
  /// The most people one entry can be split with.
  static const int maxPeople = 9;

  /// Splits [paid] evenly between you and [personIds]; each share floors to a whole rupee.
  ///
  /// The remainder stays in your part. Returns `[]` for no people or when a share would be below ₹1.
  static List<EntryShare> even(Money paid, List<int> personIds) {
    if (personIds.isEmpty) {
      return const <EntryShare>[];
    }
    final int minor = paid.currency.minorPerMajor;
    final Money each = Money(paid.amountMinor ~/ (personIds.length + 1) ~/ minor * minor, currency: paid.currency);
    if (each.amountMinor <= 0) {
      return const <EntryShare>[];
    }
    return personIds.map((int id) => EntryShare(personId: id, amount: each)).toList();
  }

  /// Sets [personId]'s share to [amount]; None when the shares would exceed [paid] (your part below ₹0).
  static Option<List<EntryShare>> withShare(Money paid, List<EntryShare> shares, int personId, Money amount) {
    final List<EntryShare> next = shares
        .map((EntryShare s) => s.personId == personId ? EntryShare(personId: personId, amount: amount) : s)
        .toList();
    final Money total = next.fold(Money.zero, (Money sum, EntryShare s) => sum + s.amount);
    return total > paid ? const None() : Some(next);
  }

  /// Whether one more person fits: under [maxPeople] and every head (you included) would get at least ₹1.
  static bool canAdd(Money paid, int currentCount) =>
      currentCount < maxPeople && paid.amountMinor ~/ (currentCount + 2) >= paid.currency.minorPerMajor;
}
