import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/bill_perforation.dart';
import '../../../core/widgets/bill_slip.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../split_copy.dart';
import 'owed_line.dart';

/// A person's paper slip (FR-PO-6): "COMING BACK FROM RAHUL", what they owe, then every share
/// oldest first, those paid back struck through. [categories] name shares that have no note.
class PersonSlip extends StatelessWidget {
  const PersonSlip({super.key, required this.balance, required this.categories});

  final PersonBalance balance;
  final Map<int, Category> categories;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return BillSlip(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(strings.comingBackEyebrow(balance.person.name.toUpperCase()), style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: HisaabSpacing.xs),
          AmountText(balance.owed, roll: false, style: Theme.of(context).textTheme.displaySmall?.copyWith(color: context.colors.displayInk)),
          const BillPerforation(),
          for (final OwedItem item in balance.items)
            OwedLine(
              key: ValueKey<int>(item.record.entryId),
              item: item,
              label: strings.splitSlipEyebrow(context.owedName(item.record, categories), context.shortDate(item.record.date)),
            ),
        ],
      ),
    );
  }
}
