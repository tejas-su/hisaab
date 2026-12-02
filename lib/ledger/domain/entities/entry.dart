import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import 'card_answers.dart';
import 'entry_draft.dart';
import 'entry_kind.dart';
import 'entry_share.dart';

/// One saved money movement, typed by the user or posted by a recurring rule (SPEC §2).
final class Entry extends Equatable {
  const Entry({
    required this.id,
    required this.amount,
    required this.kind,
    required this.categoryId,
    required this.date,
    required this.createdAt,
    this.note,
    this.recurringId,
    this.savingId,
    this.isNotLogged = false,
    this.shares = const <EntryShare>[],
    this.card = const Option<CardAnswers>.none(),
  });

  final int id;

  /// Your part: what this entry costs you. For an entry split with others it is the amount paid less
  /// [othersPart] (D227); the stored `amount_minor` is [paid].
  final Money amount;
  final EntryKind kind;
  final int categoryId;
  final CalendarDate date;

  /// When the entry was first saved; edits and Undo keep it, so it records real habits.
  final DateTime createdAt;
  final String? note;

  /// The rule that posted this entry; null for entries the user typed.
  final int? recurringId;

  /// The saving (a rule's id) a *Used* entry was paid from; null on every other kind. Apart from
  /// [recurringId] because `(recurring_id, date)` is unique (BR-9, D175).
  final int? savingId;

  /// Whether this is a *Not logged* fix (BR-18, D166): money hisaab was told about by *Fix my number*
  /// rather than spending the user typed. Set from the entry's hidden category, never stored, so
  /// every reader can tell a fix from spending without a category lookup.
  final bool isNotLogged;

  /// What others owe for this entry, one share per person; empty unless it was split (BR-25).
  final List<EntryShare> shares;

  /// Whether a card bill paid was paid in full and on time; none on every other entry and on card bills paid
  /// before these were asked (BR-27).
  final Option<CardAnswers> card;

  /// The sum of [shares]: what the user paid for others.
  Money get othersPart => shares.fold(Money(0, currency: amount.currency), (Money total, EntryShare s) => total + s.amount);

  /// What the user paid out of pocket: [amount] plus [othersPart].
  Money get paid => amount + othersPart;

  /// Whether others owe part of this entry.
  bool get isSplit => shares.isNotEmpty;

  /// Whether this entry may be split with others (spec 4.1): spending the user typed, not posted by a
  /// rule and not a *Not logged* fix.
  bool get isSplittable => kind == EntryKind.spent && recurringId == null && !isNotLogged;

  /// A copy split with [shares] instead; [paid] stays the same, so your part takes up the difference.
  Entry withShares(List<EntryShare> shares) => Entry(
        id: id,
        amount: paid - shares.fold(Money(0, currency: amount.currency), (Money total, EntryShare s) => total + s.amount),
        kind: kind,
        categoryId: categoryId,
        date: date,
        createdAt: createdAt,
        note: note,
        recurringId: recurringId,
        savingId: savingId,
        isNotLogged: isNotLogged,
        shares: shares,
        card: card,
      );

  /// The editable part of this entry, used to prefill the Add tray (SPEC FR-AD-8). Its amount is
  /// [paid], the figure the user typed.
  EntryDraft get draft => EntryDraft(amount: paid, kind: kind, categoryId: categoryId, date: date, note: note, card: card);

  @override
  List<Object?> get props => <Object?>[id, amount, kind, categoryId, date, createdAt, note, recurringId, savingId, isNotLogged, shares, card];
}
