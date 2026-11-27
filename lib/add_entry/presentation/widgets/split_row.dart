import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icon.dart';
import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/pressable.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';

/// The edit tray's *Some was for others* row, or *Split with {n}* when [entry] is already split;
/// one tap opens the split sheet (SPEC FR-PO-2).
///
/// A `sunk` row at least 48dp tall, never marigold: it is an option, not the act. It reads as one
/// button to a screen reader.
class SplitRow extends StatelessWidget {
  const SplitRow({super.key, required this.entry, required this.onTap});

  /// The entry being edited.
  final Entry entry;

  /// Called on a tap, on Enter and on a screen reader's activate.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final String label = entry.isSplit ? strings.splitWith(entry.shares.length) : strings.someForOthers;
    return Pressable(
      semanticLabel: label,
      onPressed: onTap,
      builder: (BuildContext context, bool _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: HisaabSizes.minTouchTarget),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: context.colors.sunk,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(HisaabRadii.chip)),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: HisaabSpacing.m, vertical: HisaabSpacing.s),
            child: Row(
              children: <Widget>[
                const AppIcon(AppIcons.people),
                const SizedBox(width: HisaabSpacing.s),
                Expanded(child: Text(label, style: Theme.of(context).textTheme.titleMedium)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
