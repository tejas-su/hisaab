import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icon.dart';
import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/design/hisaab_shapes.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/pressable.dart';
import '../../../l10n/gen/app_localizations.dart';

/// The pencil beside a person's name on their slip (FR-PO-6, D247): a 40dp well in a 48dp
/// target, its visible edge flush with the content edge, like Home's Settings. TalkBack reads
/// "Rename [name]"; a long-press shows "Rename". [onPressed] opens the rename sheet.
class RenamePersonButton extends StatelessWidget {
  const RenamePersonButton({super.key, required this.name, required this.onPressed});

  final String name;
  final VoidCallback onPressed;

  static const double _wellMargin = (HisaabSizes.minTouchTarget - HisaabSizes.iconWell) / 2;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    // why: without its own container, the button merges with the name heading beside it into one node.
    return Semantics(
      container: true,
      child: Tooltip(
        message: strings.renamePerson,
        excludeFromSemantics: true,
        child: Pressable(
          semanticLabel: strings.renamePersonSpoken(name),
          onPressed: onPressed,
          // why: the ring hugs the visible well, which sits at the end of the 48dp target.
          focusInset: const EdgeInsetsDirectional.only(start: 2 * _wellMargin, top: _wellMargin, bottom: _wellMargin),
          builder: (BuildContext context, bool pressed) => Container(
            width: HisaabSizes.minTouchTarget,
            height: HisaabSizes.minTouchTarget,
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              width: HisaabSizes.iconWell,
              height: HisaabSizes.iconWell,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: pressed ? context.colors.sunk : context.colors.control,
                shape: HisaabShapes.squircle(HisaabRadii.chip),
              ),
              child: const AppIcon(AppIcons.edit),
            ),
          ),
        ),
      ),
    );
  }
}
