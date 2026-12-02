import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import 'amount_mode.dart';
import 'bill_icon.dart';
import 'card_interest.dart';
import 'entry_kind.dart';
import 'recurring_draft.dart';
import 'schedule.dart';

/// A template that posts an entry on a schedule, such as salary or rent (SPEC BR-9).
final class RecurringRule extends Equatable {
  const RecurringRule({
    required this.id,
    required this.label,
    required this.amount,
    required this.kind,
    required this.categoryId,
    required this.schedule,
    required this.nextDue,
    this.isIncomeSource = false,
    this.icon = const Option<BillIcon>.none(),
    this.amountMode = AmountMode.fixed,
    this.target = const Option<Money>.none(),
    this.targetReachedFor = const Option<Money>.none(),
    this.targetReachedOn = const Option<CalendarDate>.none(),
    this.cardLimit = const Option<Money>.none(),
    this.cardInterest = const Option<CardInterest>.none(),
  });

  final int id;

  /// The user-visible name, e.g. "Rent".
  final String label;
  final Money amount;
  final EntryKind kind;
  final int categoryId;
  final Schedule schedule;

  /// The first occurrence not yet posted; only ever moves forward (SPEC E9).
  final CalendarDate nextDue;

  /// True for the salary rule whose schedule defines the pay cycle (DECISIONS D20).
  final bool isIncomeSource;

  /// The bill icon the user picked; none follows the name (D118).
  final Option<BillIcon> icon;

  /// Whether the amount is fixed, changes, or is a card bill; only fixed rules are posted by the
  /// engine (D123).
  final AmountMode amountMode;

  /// The amount this saving aims to reach; none means no target (SPEC BR-23).
  final Option<Money> target;

  /// The target the user was last told was reached, so it is announced once (SPEC BR-23).
  final Option<Money> targetReachedFor;

  /// The day [targetReachedFor] was reached (SPEC BR-23).
  final Option<CalendarDate> targetReachedOn;

  /// A card bill's limit; none when not set (BR-27, D252).
  final Option<Money> cardLimit;

  /// A card bill's interest a month; none when not set (BR-27, D252).
  final Option<CardInterest> cardInterest;

  /// The icon the bill shows: the picked one, or the one its name suggests (SPEC BR-9).
  BillIcon get shownIcon => icon.getOrElse(() => BillIcon.forName(label));

  /// This rule's fields without its id.
  RecurringDraft get draft => RecurringDraft(
        label: label,
        amount: amount,
        kind: kind,
        categoryId: categoryId,
        schedule: schedule,
        nextDue: nextDue,
        isIncomeSource: isIncomeSource,
        icon: icon,
        amountMode: amountMode,
        target: target,
        targetReachedFor: targetReachedFor,
        targetReachedOn: targetReachedOn,
        cardLimit: cardLimit,
        cardInterest: cardInterest,
      );

  /// Returns a copy with the given fields replaced.
  RecurringRule copyWith({
    String? label,
    Money? amount,
    Schedule? schedule,
    CalendarDate? nextDue,
    Option<BillIcon>? icon,
    AmountMode? amountMode,
    int? categoryId,
    Option<Money>? target,
    Option<Money>? targetReachedFor,
    Option<CalendarDate>? targetReachedOn,
    Option<Money>? cardLimit,
    Option<CardInterest>? cardInterest,
  }) =>
      RecurringRule(
        id: id,
        label: label ?? this.label,
        amount: amount ?? this.amount,
        kind: kind,
        categoryId: categoryId ?? this.categoryId,
        schedule: schedule ?? this.schedule,
        nextDue: nextDue ?? this.nextDue,
        isIncomeSource: isIncomeSource,
        icon: icon ?? this.icon,
        amountMode: amountMode ?? this.amountMode,
        target: target ?? this.target,
        targetReachedFor: targetReachedFor ?? this.targetReachedFor,
        targetReachedOn: targetReachedOn ?? this.targetReachedOn,
        cardLimit: cardLimit ?? this.cardLimit,
        cardInterest: cardInterest ?? this.cardInterest,
      );

  @override
  List<Object?> get props => <Object?>[
    id,
    label,
    amount,
    kind,
    categoryId,
    schedule,
    nextDue,
    isIncomeSource,
    icon,
    amountMode,
    target,
    targetReachedFor,
    targetReachedOn,
    cardLimit,
    cardInterest,
  ];
}
