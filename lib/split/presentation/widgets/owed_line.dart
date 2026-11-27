import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/design/hisaab_type.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../split_copy.dart';

/// One entry on the person slip (FR-PO-6): [label] ("Movie · 18 Oct") and the share. A share paid
/// back is struck through and read as "paid back"; one partly paid back reads "₹500 of ₹600".
class OwedLine extends StatelessWidget {
  const OwedLine({super.key, required this.item, required this.label});

  final OwedItem item;
  final String label;

  bool get _cleared => item.outstanding.isZero;

  bool get _partial => !_cleared && item.outstanding != item.record.amount;

  @override
  Widget build(BuildContext context) {
    final TextDecoration strike = _cleared ? TextDecoration.lineThrough : TextDecoration.none;
    final Color ink = _cleared ? context.colors.displayInk2 : context.colors.displayInk;
    return Semantics(
      container: true,
      label: _spoken(context),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: HisaabSizes.minTouchTarget),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: ink, decoration: strike)),
            ),
            const SizedBox(width: HisaabSpacing.s),
            _amount(context, ink, strike),
          ],
        ),
      ),
    );
  }

  Widget _amount(BuildContext context, Color ink, TextDecoration strike) {
    final TextStyle style = HisaabType.rowAmount(ink).copyWith(decoration: strike);
    if (!_partial) {
      return AmountText(_cleared ? item.record.amount : item.outstanding, roll: false, style: style);
    }
    final AppLocalizations strings = AppLocalizations.of(context);
    return Text(
      strings.partOf(context.money.format(item.outstanding), context.money.format(item.record.amount)),
      style: style,
    );
  }

  String _spoken(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    if (_cleared) {
      return strings.owedLineClearedSpoken(label, context.spoken(item.record.amount));
    }
    final String amount = _partial
        ? strings.partOfSpoken(context.spoken(item.outstanding), context.spoken(item.record.amount))
        : context.spoken(item.outstanding);
    return strings.spokenPair(label, amount);
  }
}
