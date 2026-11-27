import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/shake.dart';

/// The share being typed, pinned above the compact keypad (FR-PO-3): the person's [name] and the
/// [amount], which shakes each time [rejections] changes (E170).
class SplitTypedShare extends StatelessWidget {
  const SplitTypedShare({super.key, required this.name, required this.amount, required this.rejections});

  final String name;
  final Money amount;
  final int rejections;

  /// The line's height at 1x text, for the keypad body's arrangement.
  static const double extent = 56;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: HisaabSpacing.s),
    child: Shake(
      trigger: rejections,
      child: Row(
        children: <Widget>[
          Expanded(child: Text(name, style: Theme.of(context).textTheme.titleLarge)),
          const SizedBox(width: HisaabSpacing.s),
          AmountText(amount, roll: false, style: Theme.of(context).textTheme.displaySmall),
        ],
      ),
    ),
  );
}
