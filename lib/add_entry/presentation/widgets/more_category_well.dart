import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icon.dart';
import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/design/hisaab_shapes.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/pressable.dart';

/// One compact well on the *More* step: an icon with its word under it, in the icon picker's
/// look (64dp `sunk` squircle; D225). Tapping it saves into that category, or opens *New*.
///
/// [flashed] fills it `ink` while its save runs, like a grid tile (FR-AD-5).
class MoreCategoryWell extends StatelessWidget {
  const MoreCategoryWell({
    super.key,
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.flashed = false,
  });

  final AppIconData icon;
  final String label;

  /// What TalkBack reads, for example "Gym. Save".
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool flashed;

  static const double _height = 64;

  @override
  Widget build(BuildContext context) {
    final Color foreground = flashed ? context.colors.background : context.colors.ink;
    return Pressable(
      semanticLabel: semanticLabel,
      onPressed: onPressed,
      focusRadius: HisaabRadii.key,
      builder: (BuildContext context, bool pressed) => Container(
        constraints: const BoxConstraints(minHeight: _height),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: HisaabSpacing.xs, vertical: HisaabSpacing.s),
        decoration: ShapeDecoration(
          color: flashed ? context.colors.ink : (pressed ? context.colors.hairline : context.colors.sunk),
          shape: HisaabShapes.squircle(HisaabRadii.key),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppIcon(icon, color: foreground),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}
