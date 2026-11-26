import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/hisaab_snackbar.dart';
import '../../../core/widgets/hisaab_snackbar_host.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../bloc/made_undo_bloc.dart';
import '../bloc/made_undo_event.dart';
import '../bloc/made_undo_state.dart';

/// Shows "Saved in Chai" with *Undo* after a tap on the *More* sheet made a category, and
/// announces "Undone." (FR-AD-9 AC-8, D226).
///
/// Needs a [MadeUndoBloc] and a snackbar host above it, so it sits inside Home's own host.
class MadeUndoListener extends StatelessWidget {
  const MadeUndoListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocListener<MadeUndoBloc, MadeUndoState>(listener: _onState, child: child);

  static void _onState(BuildContext context, MadeUndoState state) {
    final AppLocalizations strings = AppLocalizations.of(context);
    switch (state) {
      case MadeUndoIdle():
        return;
      case MadeUndoDone():
        SemanticsService.sendAnnouncement(View.of(context), strings.undone, Directionality.of(context));
      case MadeUndoShown(:final Category category, :final Entry entry):
        final MadeUndoBloc bloc = context.read<MadeUndoBloc>();
        HisaabSnackbarHost.of(context).show(
          HisaabSnackbar(
            message: strings.savedInCategory(category.labelIn(strings)),
            action: HisaabSnackbarAction(label: strings.undo, onPressed: () => bloc.add(MadeUndoRequested(category: category, entry: entry))),
          ),
        );
    }
  }
}
