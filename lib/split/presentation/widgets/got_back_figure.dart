import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/amount_display.dart';
import '../../../core/widgets/hisaab_chip.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../bloc/got_back_state.dart';
import '../split_copy.dart';

/// The pinned part of the *Got it back* keypad (FR-PO-6): the amount typed, which shakes when a
/// key is refused (E175), the *All of it* chip beside it (below it at large text), and the slot
/// line "₹500 still to come back" or "All back".
class GotBackFigure extends StatelessWidget {
  const GotBackFigure({super.key, required this.state, required this.onAll});

  final GotBackState state;
  final VoidCallback onAll;

  /// The text scale from which the chip drops below the amount.
  static const double stackChipFrom = 1.3;

  static const double _amountExtent = 64;
  static const double _slotExtent = 28;
  static const double _chipExtent = HisaabSizes.minTouchTarget + HisaabSpacing.s;

  /// The figure's height at 1x text, for the keypad body's arrangement.
  static double extent(BuildContext context) =>
      _amountExtent + _slotExtent + (_stacked(context) ? _chipExtent : 0);

  static bool _stacked(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) >= stackChipFrom;

  @override
  Widget build(BuildContext context) {
    final Widget amount = AmountDisplay(amount: state.typed, rejections: state.rejections);
    final Widget chip = HisaabChip(
      key: const ValueKey<String>('got-back-all'),
      label: AppLocalizations.of(context).allOfIt,
      selected: state.allSelected,
      onPressed: onAll,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: HisaabSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_stacked(context)) ...<Widget>[amount, const SizedBox(height: HisaabSpacing.s), Align(alignment: AlignmentDirectional.centerStart, child: chip)]
          else Row(children: <Widget>[Expanded(child: amount), const SizedBox(width: HisaabSpacing.s), chip]),
          _slot(context),
        ],
      ),
    );
  }

  Widget _slot(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final bool allBack = state.left.isZero;
    return Text(
      allBack ? strings.allBack : strings.stillToComeBack(context.money.format(state.left)),
      key: const ValueKey<String>('got-back-slot'),
      semanticsLabel: allBack ? strings.allBack : strings.stillToComeBackSpoken(context.spoken(state.left)),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.ink2),
    );
  }
}
