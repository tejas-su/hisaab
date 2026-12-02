import 'package:material_ui/material_ui.dart';

import '../../../../core/design/hisaab_dimensions.dart';
import '../../../../core/design/hisaab_shapes.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../l10n/gen/app_localizations.dart';

/// One card check meter (SPEC FR-SE-1 AC-C1): its [label], "k of n", and one pip per bill in [answers], oldest
/// first: filled for yes, outlined for no, so state never rests on colour (D251).
class CardPipsMeter extends StatelessWidget {
  const CardPipsMeter({super.key, required this.label, required this.answers});

  final String label;
  final List<bool> answers;

  static const double _pipHeight = 12;
  static const double _pipGap = 6;
  static const double _pipRadius = 4;
  static const double _edge = 1.5;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final int yes = answers.where((bool a) => a).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Expanded(child: Text(label, style: text.bodyMedium?.copyWith(color: context.colors.displayInk))),
            Text(AppLocalizations.of(context).cardCheckCount(yes, answers.length), style: text.titleMedium?.copyWith(color: context.colors.displayInk)),
          ],
        ),
        const SizedBox(height: HisaabSpacing.xs + 2),
        Row(
          children: <Widget>[
            for (final (int index, bool answer) in answers.indexed) ...<Widget>[
              if (index > 0) const SizedBox(width: _pipGap),
              Expanded(child: _pip(context, answer)),
            ],
          ],
        ),
      ],
    );
  }

  Widget _pip(BuildContext context, bool filled) => Container(
        height: _pipHeight,
        decoration: ShapeDecoration(
          color: filled ? context.colors.displayInk : context.colors.clear,
          shape: HisaabShapes.squircle(_pipRadius, side: filled ? BorderSide.none : BorderSide(color: context.colors.displayInk2, width: _edge)),
        ),
      );
}
