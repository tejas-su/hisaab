import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icon.dart';
import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/dashed_edge_painter.dart';
import '../../../core/widgets/pressable.dart';
import '../../../l10n/gen/app_localizations.dart';

/// The dashed *+ Name* chip after the name chips (FR-PO-3): a place for a person, not one, so it
/// has a 1.5dp dashed `ink2` edge and no fill, like the *New* category tile.
class AddNameChip extends StatelessWidget {
  const AddNameChip({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return Pressable(
      semanticLabel: strings.addNameSpoken,
      onPressed: onPressed,
      builder: (BuildContext context, bool pressed) => CustomPaint(
        painter: DashedEdgePainter(color: context.colors.ink2, radius: HisaabRadii.chip),
        child: Container(
          constraints: const BoxConstraints(minHeight: HisaabSizes.minTouchTarget, minWidth: HisaabSizes.minTouchTarget),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: HisaabSpacing.m, vertical: HisaabSpacing.xs),
          decoration: BoxDecoration(
            color: pressed ? context.colors.sunk : null,
            borderRadius: BorderRadius.circular(HisaabRadii.chip),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const AppIcon(AppIcons.add, size: 18),
              const SizedBox(width: HisaabSpacing.xs),
              Text(strings.addName, style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15)),
            ],
          ),
        ),
      ),
    );
  }
}
