import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';

/// The split sheet while the name chips show (FR-PO-3): the [lead] and [chips] scroll, and the
/// [done] key stays pinned above the keyboard and the bottom system inset (E183).
class SplitChipsBody extends StatelessWidget {
  const SplitChipsBody({super.key, required this.lead, required this.chips, required this.done});

  final Widget lead;
  final Widget chips;
  final Widget done;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(
      HisaabSpacing.gutter,
      0,
      HisaabSpacing.gutter,
      HisaabSpacing.gutter + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Flexible(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[lead, chips]),
          ),
        ),
        const SizedBox(height: HisaabSpacing.m),
        done,
      ],
    ),
  );
}
