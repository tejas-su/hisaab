import 'package:fpdart/fpdart.dart' hide State;
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/hisaab_dimensions.dart';
import '../../../../core/design/hisaab_shapes.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/money/money.dart';
import '../../../../core/widgets/bill_perforation.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../../ledger/ledger.dart';
import 'card_check_copy.dart';
import 'card_limit_meter.dart';
import 'card_pips_meter.dart';

/// *How the card is going* on a card bill's slip (SPEC FR-SE-1 AC-C1, BR-27, D251): the window, *Paid it all* and
/// *Paid on time* as pips, *Limit used* or the line in its place, and one tip, after a perforation. TalkBack reads it
/// as one sentence.
class CardCheckBlock extends StatelessWidget {
  const CardCheckBlock({super.key, required this.check, required this.card});

  final CardCheck check;

  /// The card bill, for its limit and its interest rate.
  final RecurringRule card;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: context.cardCheckSpoken(check, card),
      excludeSemantics: true,
      child: Column(
        key: const ValueKey<String>('card-check'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const BillPerforation(),
          Text(strings.cardCheckTitle, style: text.titleMedium?.copyWith(color: context.colors.displayInk)),
          Text(strings.cardCheckWindow(check.count), style: text.bodySmall?.copyWith(color: context.colors.displayInk2)),
          const SizedBox(height: _gap),
          CardPipsMeter(label: strings.billPaidAll, answers: check.answers.map((CardAnswers a) => a.paidInFull).toList()),
          const SizedBox(height: _gap),
          CardPipsMeter(label: strings.cardCheckOnTime, answers: check.answers.map((CardAnswers a) => a.onTime).toList()),
          const SizedBox(height: _gap),
          _limit(context),
          const SizedBox(height: _gap),
          _tip(context),
          const SizedBox(height: HisaabSpacing.s),
        ],
      ),
    );
  }

  Widget _limit(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final TextStyle? quiet = Theme.of(context).textTheme.bodySmall?.copyWith(color: context.colors.displayInk2);
    return switch ((card.cardLimit, check.limitBill, check.limitUsedPercent)) {
      (Some<Money>(value: final Money limit), Some<Money>(value: final Money bill), Some<int>(value: final int percent)) =>
        CardLimitMeter(percent: percent, bill: bill, limit: limit),
      (Some<Money>(), _, _) => Text(strings.cardCheckNoFullBill, style: quiet),
      _ => Text(strings.cardCheckNoLimit, style: quiet),
    };
  }

  Widget _tip(BuildContext context) => Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: HisaabSpacing.m, vertical: 10),
        decoration: ShapeDecoration(color: context.colors.sunk, shape: HisaabShapes.squircle(HisaabRadii.chip)),
        child: Text(context.cardTip(check, card), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.ink)),
      );
}
