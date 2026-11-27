import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/design/hisaab_shapes.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/pressable.dart';

/// A full-width quiet key under a slip (FR-PO-6): `sunk` for *Won't pay* and *Count it as mine*,
/// or [plain] (no fill) for *Keep waiting*. Never marigold and never red: these keys don't act on
/// today, and state is said in words (UI_DESIGN §5.8).
class SlipKey extends StatelessWidget {
  const SlipKey({super.key, required this.label, required this.onPressed, this.plain = false});

  final String label;
  final VoidCallback? onPressed;
  final bool plain;

  static const double _height = 56;

  @override
  Widget build(BuildContext context) => Pressable(
    semanticLabel: label,
    onPressed: onPressed,
    focusRadius: HisaabRadii.key,
    builder: (BuildContext context, bool pressed) => Container(
      constraints: const BoxConstraints(minHeight: _height),
      alignment: Alignment.center,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: HisaabSpacing.l, vertical: HisaabSpacing.s),
      decoration: ShapeDecoration(
        color: pressed ? context.colors.hairline : (plain ? context.colors.clear : context.colors.sunk),
        shape: HisaabShapes.squircle(HisaabRadii.key),
      ),
      child: Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}
