import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/hisaab_snackbar.dart';
import '../../core/widgets/hisaab_snackbar_host.dart';
import '../../l10n/gen/app_localizations.dart';
import '../bloc/update_bloc.dart';
import '../bloc/update_event.dart';
import '../bloc/update_state.dart';

/// Shows "A new version is ready." with *Restart* once Play has downloaded a newer build (D248).
///
/// Needs an [UpdateBloc] and a [HisaabSnackbarHost] above it. A notice that times out comes back
/// on the next cold start, since Play keeps the download.
class UpdateReadyListener extends StatelessWidget {
  const UpdateReadyListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocListener<UpdateBloc, UpdateState>(
        listenWhen: (UpdateState _, UpdateState next) => next is UpdateReady,
        listener: _showReady,
        child: child,
      );

  static void _showReady(BuildContext context, UpdateState _) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final UpdateBloc bloc = context.read<UpdateBloc>();
    HisaabSnackbarHost.of(context).show(
      HisaabSnackbar(
        message: strings.updateReady,
        action: HisaabSnackbarAction(label: strings.updateRestart, onPressed: () => bloc.add(const UpdateInstallRequested())),
      ),
    );
  }
}
