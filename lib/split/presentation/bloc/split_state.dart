import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/money/money.dart';
import '../../../ledger/ledger.dart';

/// What the split sheet shows (FR-PO-3).
sealed class SplitState extends Equatable {
  const SplitState();

  @override
  List<Object?> get props => <Object?>[];
}

/// Reading the people for the name chips.
final class SplitLoading extends SplitState {
  const SplitLoading();
}

/// The sheet for [entry]: the name chips, who is [picked] and their [shares].
final class SplitEditing extends SplitState {
  const SplitEditing({
    required this.entry,
    required this.people,
    required this.picked,
    required this.shares,
    this.editing = const Option<int>.none(),
    this.fresh = false,
    this.failed = false,
    this.rejections = 0,
    this.namesAdded = 0,
  });

  final Entry entry;

  /// Every person, most recently used first; the name chips.
  final List<Person> people;

  /// The ids of the people the entry is split with, in the order they were picked.
  final List<int> picked;

  /// One share per picked person.
  final List<EntryShare> shares;

  /// The person whose share is being typed; none while the chips show.
  final Option<int> editing;

  /// True until the first key after [editing] opens, so that key replaces the share.
  final bool fresh;

  /// The last read or save failed; "Couldn't save. Try again." shows.
  final bool failed;

  /// Counts refused taps and keys, so the refused control can shake each time.
  final int rejections;

  /// Counts names added from the field, so the field can close after each one.
  final int namesAdded;

  /// What the user paid for the entry.
  Money get paid => entry.paid;

  /// The sum of [shares]: what comes back to the user.
  Money get othersPart => shares.fold(Money(0, currency: paid.currency), (Money sum, EntryShare s) => sum + s.amount);

  /// What is left for the user: [paid] less [othersPart].
  Money get yourPart => paid - othersPart;

  /// The person called [id], if they are in [people].
  Option<Person> personWith(int id) => Option<Person>.fromNullable(people.where((Person p) => p.id == id).firstOrNull);

  /// Returns a copy with the given fields replaced; [failed] resets unless passed.
  SplitEditing copyWith({
    List<Person>? people,
    List<int>? picked,
    List<EntryShare>? shares,
    Option<int>? editing,
    bool? fresh,
    bool failed = false,
    int? rejections,
    int? namesAdded,
  }) => SplitEditing(
    entry: entry,
    people: people ?? this.people,
    picked: picked ?? this.picked,
    shares: shares ?? this.shares,
    editing: editing ?? this.editing,
    fresh: fresh ?? this.fresh,
    failed: failed,
    rejections: rejections ?? this.rejections,
    namesAdded: namesAdded ?? this.namesAdded,
  );

  @override
  List<Object?> get props => <Object?>[entry, people, picked, shares, editing, fresh, failed, rejections, namesAdded];
}

/// *Done* was pressed and the split is being written; [editing] is still shown.
final class SplitSaving extends SplitState {
  const SplitSaving(this.editing);

  final SplitEditing editing;

  @override
  List<Object?> get props => <Object?>[editing];
}

/// The split was saved; the sheet closes.
final class SplitSaved extends SplitState {
  const SplitSaved();
}
