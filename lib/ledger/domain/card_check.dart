import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../core/money/money.dart';
import 'entities/card_answers.dart';
import 'entities/entry.dart';
import 'entities/entry_kind.dart';
import 'entities/recurring_rule.dart';

/// A card bill paid with its answers.
typedef _Paid = ({Entry entry, CardAnswers answers});

/// The one tip the card check shows, the first that matches in this order (SPEC BR-27).
enum CardTip {
  /// The newest bill was paid after its due day.
  late,

  /// The newest bill was paid in part.
  part,

  /// The newest bill paid in full used more than [CardCheck.goodUsePercent] of the limit.
  highUse,

  /// None of the above.
  allGood,
}

/// How a credit card is going over its newest answered payments: paid in full, on time, and limit used
/// (SPEC BR-27, D251). Read only by the card's bill sheet and the Ask AI export; it moves no number.
final class CardCheck extends Equatable {
  const CardCheck({required this.answers, required this.limitBill, required this.limitUsedPercent, required this.tip});

  /// How many answered payments the check looks at, at most.
  static const int window = 6;

  /// The share of the limit that is still good for a credit score; more gives [CardTip.highUse].
  static const int goodUsePercent = 30;

  /// The answers of the window, oldest first; 1 to [window] of them.
  final List<CardAnswers> answers;

  /// The newest window payment made in full, when the card has a limit; none otherwise.
  final Option<Money> limitBill;

  /// [limitBill] as a whole percent of the card's limit, floored; may pass 100.
  final Option<int> limitUsedPercent;
  final CardTip tip;

  /// How many payments the check looks at.
  int get count => answers.length;

  /// How many of them were paid in full.
  int get paidInFull => answers.where((CardAnswers a) => a.paidInFull).length;

  /// How many of them were paid by their due day.
  int get onTime => answers.where((CardAnswers a) => a.onTime).length;

  /// The check of [card] from [entries], which may hold any entries; none when no payment of [card] has answers.
  static Option<CardCheck> of({required RecurringRule card, required List<Entry> entries}) {
    final List<_Paid> newestFirst = _answered(card, entries).take(window).toList();
    if (newestFirst.isEmpty) {
      return const Option<CardCheck>.none();
    }
    final Option<Money> limitBill = card.cardLimit.flatMap((Money _) => _newestFull(newestFirst));
    final Option<int> percent = card.cardLimit.flatMap(
      (Money limit) => limitBill.map((Money bill) => bill.amountMinor * 100 ~/ limit.amountMinor),
    );
    return Option<CardCheck>.of(CardCheck(
      answers: newestFirst.reversed.map((_Paid p) => p.answers).toList(growable: false),
      limitBill: limitBill,
      limitUsedPercent: percent,
      tip: _tipFor(newestFirst.first.answers, percent),
    ));
  }

  static List<_Paid> _answered(RecurringRule card, List<Entry> entries) => entries
      .where((Entry e) => e.recurringId == card.id && e.kind == EntryKind.cardPaid)
      .expand((Entry e) => e.card.match(() => const <_Paid>[], (CardAnswers a) => <_Paid>[(entry: e, answers: a)]))
      .toList()
    ..sort(_newestFirst);

  static int _newestFirst(_Paid a, _Paid b) {
    final int byDate = b.entry.date.compareTo(a.entry.date);
    return byDate != 0 ? byDate : b.entry.id.compareTo(a.entry.id);
  }

  static Option<Money> _newestFull(List<_Paid> newestFirst) =>
      Option<_Paid>.fromNullable(newestFirst.where((_Paid p) => p.answers.paidInFull).firstOrNull).map((_Paid p) => p.entry.amount);

  static CardTip _tipFor(CardAnswers newest, Option<int> percent) {
    if (!newest.onTime) {
      return CardTip.late;
    }
    if (!newest.paidInFull) {
      return CardTip.part;
    }
    return percent.match(() => false, (int p) => p > goodUsePercent) ? CardTip.highUse : CardTip.allGood;
  }

  @override
  List<Object?> get props => <Object?>[answers, limitBill, limitUsedPercent, tip];
}
