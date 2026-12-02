import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

/// A credit card's interest a month, as Indian statements print it ("3.75% p.m."), held in hundredths of a
/// percent so it stays an `int` (SPEC BR-27, D252).
final class CardInterest extends Equatable {
  const CardInterest._(this.hundredths);

  /// The lowest rate that can be set: 0.01%.
  static const int minHundredths = 1;

  /// The highest rate that can be set: 9.99%.
  static const int maxHundredths = 999;

  /// The rate for [hundredths] of a percent (375 is 3.75%), or [None] outside 1 to 999.
  static Option<CardInterest> of(int hundredths) => hundredths >= minHundredths && hundredths <= maxHundredths
      ? Option<CardInterest>.of(CardInterest._(hundredths))
      : const Option<CardInterest>.none();

  /// Hundredths of a percent a month, 1 to 999.
  final int hundredths;

  /// The rate as text with two decimals and a percent sign: "3.75%", "3.50%", "0.05%".
  String get percentText => percentTextOf(hundredths);

  /// [hundredths] of a percent as [percentText] does, for a rate still being typed (0 reads "0.00%").
  static String percentTextOf(int hundredths) => '${hundredths ~/ 100}.${(hundredths % 100).toString().padLeft(2, '0')}%';

  @override
  List<Object?> get props => <Object?>[hundredths];
}
