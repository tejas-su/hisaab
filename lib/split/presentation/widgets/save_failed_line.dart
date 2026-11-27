import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../bloc/coming_back_bloc.dart';
import '../bloc/coming_back_state.dart';

/// "Couldn't save. Try again." on a *Coming back* sheet while the `ComingBackBloc` above it says
/// the last save failed; nothing otherwise.
class SaveFailedLine extends StatelessWidget {
  const SaveFailedLine({super.key});

  @override
  Widget build(BuildContext context) {
    final bool failed = context.select(
      (ComingBackBloc bloc) => switch (bloc.state) {
        ComingBackReady(:final bool failed) => failed,
        ComingBackLoading() || ComingBackFailed() => false,
      },
    );
    if (!failed) {
      return const SizedBox.shrink();
    }
    return Semantics(
      liveRegion: true,
      child: Text(AppLocalizations.of(context).couldntSave, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
