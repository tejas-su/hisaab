import 'package:flutter/gestures.dart' show PointerEnterEvent, PointerExitEvent;
import 'package:material_ui/material_ui.dart';

import '../design/app_icon.dart';
import '../design/app_icons.dart';
import '../design/hisaab_dimensions.dart';
import '../design/hisaab_shapes.dart';
import '../extensions/build_context_extensions.dart';
import 'pressable.dart';

/// A tappable `sunk` row for Home's nudge slot: a [glyph] in a well, a [title], an optional [body]
/// line and a chevron (SPEC FR-HO-3). It is never marigold. A tap calls [onTap]; the screen reader
/// reads [semanticLabel] and [semanticHint] as one button.
class NudgeLineRow extends StatefulWidget {
  /// Creates the row.
  const NudgeLineRow({
    super.key,
    required this.glyph,
    required this.title,
    required this.semanticLabel,
    required this.semanticHint,
    required this.onTap,
    this.body,
  });

  final AppIconData glyph;
  final String title;
  final String? body;
  final String semanticLabel;
  final String semanticHint;
  final VoidCallback onTap;

  static const double _minHeight = 56;
  static const double _radius = 18;

  // why: the row spans the hero card's width and its well's glyph lands on the card's content
  // inset, as the due-soon row's does.
  static const double _startInset = HisaabSpacing.m;

  @override
  State<NudgeLineRow> createState() => _NudgeLineRowState();
}

class _NudgeLineRowState extends State<NudgeLineRow> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String? body = widget.body;
    return MouseRegion(
      onEnter: (PointerEnterEvent _) => setState(() => _hovered = true),
      onExit: (PointerExitEvent _) => setState(() => _hovered = false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (bool focused) => setState(() => _focused = focused),
        child: Pressable(
          semanticLabel: widget.semanticLabel,
          semanticHint: widget.semanticHint,
          focusRadius: NudgeLineRow._radius,
          onPressed: widget.onTap,
          builder: (BuildContext context, bool pressed) => Container(
            constraints: const BoxConstraints(minHeight: NudgeLineRow._minHeight),
            padding: const EdgeInsetsDirectional.fromSTEB(
              NudgeLineRow._startInset,
              HisaabSpacing.s,
              HisaabSpacing.m,
              HisaabSpacing.s,
            ),
            decoration: ShapeDecoration(
              color: pressed ? context.colors.hairline : context.colors.sunk,
              shape: HisaabShapes.squircle(
                NudgeLineRow._radius,
                side: _hovered || _focused ? BorderSide(color: context.colors.ink2) : BorderSide.none,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: HisaabSizes.iconWell,
                  height: HisaabSizes.iconWell,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: context.colors.surface,
                    shape: HisaabShapes.squircle(HisaabRadii.chip),
                  ),
                  child: AppIcon(widget.glyph),
                ),
                const SizedBox(width: HisaabSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(widget.title, style: text.bodyMedium),
                      if (body != null) Text(body, style: text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: HisaabSpacing.s),
                AppIcon(AppIcons.next, size: 18, color: context.colors.ink2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
