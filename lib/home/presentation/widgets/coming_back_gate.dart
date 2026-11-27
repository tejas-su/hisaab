import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/home_lines_bloc.dart';
import '../bloc/home_lines_state.dart';

/// Builds Home's coming-back line only while no reached, install or missed-log line holds the nudge
/// slot, since Home only ever shows one line (SPEC FR-PO-4, D232). Needs a [HomeLinesBloc] above it.
class ComingBackGate extends StatelessWidget {
  /// Creates the gate around the coming-back slot's [builder].
  const ComingBackGate({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => BlocBuilder<HomeLinesBloc, HomeLinesState>(
    buildWhen: (HomeLinesState previous, HomeLinesState current) => _taken(previous) != _taken(current),
    builder: (BuildContext context, HomeLinesState state) => _taken(state) ? const SizedBox.shrink() : builder(context),
  );

  static bool _taken(HomeLinesState state) => state.reached.isSome() || state.install || state.missed.isSome();
}
