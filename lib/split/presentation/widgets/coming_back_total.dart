import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../split_copy.dart';

/// The top of *Coming back* (FR-PO-5): "To come back to you", the [total], and "from 3 people ·
/// not counted as your spending" for [people]. It reads as one sentence.
class ComingBackTotal extends StatelessWidget {
  const ComingBackTotal({super.key, required this.total, required this.people});

  final Money total;
  final int people;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle? caption = text.bodyMedium?.copyWith(color: context.colors.ink2);
    final String from = strings.comingBackFrom(people);
    return Semantics(
      container: true,
      label: strings.spokenPair(strings.spokenPair(strings.comingBackTotalLabel, context.spoken(total)), from),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(strings.comingBackTotalLabel, style: caption),
          const SizedBox(height: HisaabSpacing.xs),
          AmountText(total, style: text.displayMedium),
          Text(from, style: caption),
        ],
      ),
    );
  }
}
