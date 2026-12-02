import 'package:material_ui/material_ui.dart';

import '../../../../core/design/hisaab_dimensions.dart';
import '../../../../core/design/hisaab_shapes.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/money/money.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../../ledger/ledger.dart';

/// The card check's *Limit used* meter (SPEC FR-SE-1 AC-C1, D251): "{p}%", a bar filled to at most 100% with a tick at
/// [CardCheck.goodUsePercent], and the bill against the limit. Draws only when [percent] and [bill] are known.
class CardLimitMeter extends StatelessWidget {
  const CardLimitMeter({super.key, required this.percent, required this.bill, required this.limit});

  final int percent;
  final Money bill;
  final Money limit;

  static const double _barHeight = 12;
  static const double _radius = 4;
  static const double _tickWidth = 2;
  static const double _tickOverhang = 3;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle? quiet = text.bodySmall?.copyWith(color: context.colors.displayInk2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Expanded(child: Text(strings.cardCheckLimitUsed, style: text.bodyMedium?.copyWith(color: context.colors.displayInk))),
            Text(strings.cardCheckPercent(percent), style: text.titleMedium?.copyWith(color: context.colors.displayInk)),
          ],
        ),
        const SizedBox(height: HisaabSpacing.xs + 2),
        SizedBox(height: _barHeight + 2 * _tickOverhang, child: LayoutBuilder(builder: _bar)),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            // why: a box twice the tick's share, text centred, puts the label's middle under the tick.
            widthFactor: 2 * CardCheck.goodUsePercent / 100,
            alignment: AlignmentDirectional.centerStart,
            child: Text(strings.cardCheckGoodMark, textAlign: TextAlign.center, style: quiet),
          ),
        ),
        Text(strings.cardCheckLimitBill(context.money.format(bill), context.money.format(limit)), style: quiet),
      ],
    );
  }

  Widget _bar(BuildContext context, BoxConstraints constraints) {
    final double width = constraints.maxWidth;
    final double tickStart = width * CardCheck.goodUsePercent / 100 - _tickWidth / 2;
    return Stack(
      children: <Widget>[
        PositionedDirectional(
          start: 0,
          end: 0,
          top: _tickOverhang,
          height: _barHeight,
          child: DecoratedBox(decoration: ShapeDecoration(color: context.colors.blockIdle, shape: HisaabShapes.squircle(_radius))),
        ),
        PositionedDirectional(
          start: 0,
          top: _tickOverhang,
          height: _barHeight,
          width: width * percent.clamp(0, 100) / 100,
          child: DecoratedBox(decoration: ShapeDecoration(color: context.colors.displayInk, shape: HisaabShapes.squircle(_radius))),
        ),
        PositionedDirectional(
          start: tickStart,
          top: 0,
          bottom: 0,
          width: _tickWidth,
          child: ColoredBox(color: context.colors.displayInk2),
        ),
      ],
    );
  }
}
