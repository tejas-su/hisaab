import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/design/hisaab_motion.dart';
import '../bloc/coming_back_bloc.dart';
import '../bloc/coming_back_state.dart';
import 'coming_back_row.dart';

/// The nudge slot's lowest item: "₹3,300 to come back from 3 people" while anyone owes the user
/// anything, else nothing (SPEC FR-PO-4). Needs a [ComingBackBloc] above it; Home hides it when a
/// line above holds the slot (D232).
///
/// A tap calls [onOpen]. The slot collapses over the `resize` token; with reduced motion the line
/// fades in 150 ms and the height follows at once.
class ComingBackSlot extends StatelessWidget {
  /// Creates the slot; [onOpen] opens *Coming back*.
  const ComingBackSlot({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = HisaabMotion.reduceMotion(context);
    return BlocBuilder<ComingBackBloc, ComingBackState>(
      builder: (BuildContext context, ComingBackState state) {
        final Widget line = AnimatedSwitcher(
          duration: reduceMotion ? HisaabMotion.reducedCrossfade : Duration.zero,
          child: switch (state) {
            ComingBackReady(:final balances, :final total) when !total.isZero => Padding(
              key: const ValueKey<String>('coming-back-line'),
              padding: const EdgeInsetsDirectional.only(top: HisaabSpacing.m),
              child: ComingBackRow(balances: balances, total: total, onTap: onOpen),
            ),
            _ => const SizedBox(width: double.infinity),
          },
        );
        // why: AnimatedSize asserts with a zero duration, and reduced motion wants the height at once.
        return reduceMotion
            ? line
            : AnimatedSize(
                alignment: AlignmentDirectional.topStart,
                duration: HisaabMotion.resize,
                curve: HisaabMotion.easeOut,
                child: line,
              );
      },
    );
  }
}
