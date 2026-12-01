import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../bloc/coming_back_bloc.dart';
import '../bloc/coming_back_state.dart';

/// "Someone is already called Priya." on the rename sheet while the `ComingBackBloc` above it says
/// the last rename, to [name], was refused (E199); nothing otherwise.
class NameTakenLine extends StatelessWidget {
  const NameTakenLine({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final bool taken = context.select(
      (ComingBackBloc bloc) => switch (bloc.state) {
        ComingBackReady(:final bool nameTaken) => nameTaken,
        ComingBackLoading() || ComingBackFailed() => false,
      },
    );
    if (!taken) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: HisaabSpacing.s),
      child: Semantics(
        liveRegion: true,
        child: Text(AppLocalizations.of(context).personNameTaken(name), style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}
