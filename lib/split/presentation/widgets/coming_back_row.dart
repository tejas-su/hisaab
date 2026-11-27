import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icons.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/nudge_line_row.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../split_copy.dart';

/// The Home line "₹3,300 to come back from 3 people", or "… from Rahul" for one person, as a
/// tappable `sunk` nudge row in the due-soon row's shape (SPEC FR-PO-4). It is never marigold.
class ComingBackRow extends StatelessWidget {
  /// Creates the row for [balances], whose sum is [total]; [onTap] opens *Coming back*.
  const ComingBackRow({super.key, required this.balances, required this.total, required this.onTap});

  final List<PersonBalance> balances;
  final Money total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final String name = balances.length == 1 ? balances.first.person.name : '';
    return NudgeLineRow(
      glyph: AppIcons.people,
      title: strings.comingBackLine(context.money.format(total), balances.length, name),
      semanticLabel: strings.comingBackLineSpoken(context.spoken(total), balances.length, name),
      semanticHint: strings.comingBackOpensHint,
      onTap: onTap,
    );
  }
}
