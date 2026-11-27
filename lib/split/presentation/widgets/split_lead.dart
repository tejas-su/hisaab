import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/widgets/hisaab_back_button.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../bloc/split_state.dart';
import 'split_slip.dart';

/// The top of the split sheet, which scrolls (FR-PO-3): Back and "Who was it for?", the slip, and
/// "Couldn't save. Try again." after a failed read or save (E181).
class SplitLead extends StatelessWidget {
  const SplitLead({super.key, required this.state, required this.category, required this.onOpen, required this.onClose});

  final SplitEditing state;
  final String category;
  final ValueChanged<int> onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const HisaabBackButton(),
            const SizedBox(width: HisaabSpacing.s),
            Expanded(child: Semantics(header: true, child: Text(strings.splitTitle, style: text.titleLarge))),
          ],
        ),
        const SizedBox(height: HisaabSpacing.m),
        SplitSlip(state: state, category: category, onOpen: onOpen, onClose: onClose),
        if (state.failed) ...<Widget>[
          const SizedBox(height: HisaabSpacing.s),
          Semantics(liveRegion: true, child: Text(strings.couldntSave, style: text.titleMedium)),
        ],
        const SizedBox(height: HisaabSpacing.m),
      ],
    );
  }
}
