import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/design/hisaab_shapes.dart';
import '../../../core/design/hisaab_type.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/pressable.dart';
import '../../../l10n/gen/app_localizations.dart';

/// One line on the split slip: a [well], the [name] with an optional [detail], and the [amount]
/// (FR-PO-3). It reads "{name}, {amount in words}".
///
/// With [onPressed] it is a button that opens the keypad for that share; [editing] rings the
/// amount while it is being typed. The *You* row has no [onPressed].
class ShareRow extends StatelessWidget {
  const ShareRow({
    super.key,
    required this.well,
    required this.name,
    required this.amount,
    this.detail,
    this.editing = false,
    this.onPressed,
  });

  /// The person's initial or the *You* glyph, drawn in a 36dp well.
  final Widget well;
  final String name;
  final Money amount;
  final String? detail;
  final bool editing;
  final VoidCallback? onPressed;

  static const double _well = 36;
  static const double _ring = 2;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final String spoken = strings.spokenPair(name, strings.spokenAmount(context.money.digits(amount)));
    final VoidCallback? tap = onPressed;
    if (tap == null) {
      return Semantics(container: true, label: spoken, excludeSemantics: true, child: _row(context, pressed: false));
    }
    return Pressable(
      semanticLabel: spoken,
      semanticHint: strings.splitShareHint,
      selected: editing,
      onPressed: tap,
      builder: (BuildContext context, bool pressed) => _row(context, pressed: pressed),
    );
  }

  Widget _row(BuildContext context, {required bool pressed}) {
    final TextTheme text = Theme.of(context).textTheme;
    final String? second = detail;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: HisaabSizes.minTouchTarget),
      child: Row(
        children: <Widget>[
          Container(
            width: _well,
            height: _well,
            alignment: Alignment.center,
            decoration: ShapeDecoration(color: context.colors.hairline, shape: HisaabShapes.squircle(HisaabRadii.chip)),
            child: well,
          ),
          const SizedBox(width: HisaabSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(name, style: text.bodyLarge?.copyWith(color: context.colors.displayInk)),
                if (second != null) Text(second, style: text.bodySmall?.copyWith(color: context.colors.displayInk2)),
              ],
            ),
          ),
          const SizedBox(width: HisaabSpacing.s),
          _amount(context),
        ],
      ),
    );
  }

  Widget _amount(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.symmetric(horizontal: HisaabSpacing.s, vertical: 2),
    decoration: ShapeDecoration(
      shape: HisaabShapes.squircle(
        HisaabRadii.block,
        side: editing ? BorderSide(color: context.colors.displayInk, width: _ring) : BorderSide.none,
      ),
    ),
    child: AmountText(amount, roll: false, style: HisaabType.rowAmount(context.colors.displayInk)),
  );
}
