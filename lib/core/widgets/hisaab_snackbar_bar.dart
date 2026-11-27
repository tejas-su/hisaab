import 'package:material_ui/material_ui.dart';

import '../design/hisaab_dimensions.dart';
import '../design/hisaab_shapes.dart';
import '../extensions/build_context_extensions.dart';
import 'hisaab_snackbar.dart';
import 'pressable.dart';

/// The snackbar pill: [snackbar]'s message on `inverse`, and its action as words in the page colour.
///
/// Drawn by `HisaabSnackbarHost`; [onAction] gets the action when it is tapped.
class HisaabSnackbarBar extends StatelessWidget {
  const HisaabSnackbarBar({super.key, required this.snackbar, required this.onAction});

  final HisaabSnackbar snackbar;
  final ValueChanged<HisaabSnackbarAction> onAction;

  @override
  Widget build(BuildContext context) {
    final HisaabSnackbarAction? action = snackbar.action;
    final TextTheme text = Theme.of(context).textTheme;
    final Color onBar = context.colors.background;
    return Container(
      constraints: const BoxConstraints(minHeight: HisaabSizes.minTouchTarget + HisaabSpacing.s),
      padding: EdgeInsetsDirectional.fromSTEB(
        HisaabSpacing.gutter,
        HisaabSpacing.s,
        action == null && snackbar.secondAction == null ? HisaabSpacing.gutter : HisaabSpacing.s,
        HisaabSpacing.s,
      ),
      decoration: ShapeDecoration(color: context.colors.inverse, shape: HisaabShapes.squircle(HisaabRadii.card)),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              snackbar.message,
              semanticsLabel: snackbar.semanticsLabel,
              style: text.bodyMedium?.copyWith(color: onBar),
            ),
          ),
          for (final HisaabSnackbarAction button in <HisaabSnackbarAction>[
            ?snackbar.secondAction,
            ?action,
          ]) ...<Widget>[const SizedBox(width: HisaabSpacing.m), _ActionButton(action: button, onAction: onAction)],
        ],
      ),
    );
  }
}

/// One word-button in the bar: its own semantics node, at least 48dp square.
class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action, required this.onAction});

  final HisaabSnackbarAction action;
  final ValueChanged<HisaabSnackbarAction> onAction;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = Theme.of(context).textTheme.labelLarge?.copyWith(color: context.colors.background);
    // why: its own node, or the button merges into the live region and the message reads as Undo.
    return Semantics(
      container: true,
      child: Pressable(
        semanticLabel: action.label,
        onPressed: () => onAction(action),
        builder: (BuildContext _, bool _) => ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: HisaabSizes.minTouchTarget,
            minHeight: HisaabSizes.minTouchTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: HisaabSpacing.m),
              child: Text(action.label, style: style),
            ),
          ),
        ),
      ),
    );
  }
}
