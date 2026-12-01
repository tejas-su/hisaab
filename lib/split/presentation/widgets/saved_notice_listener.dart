import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/hisaab_snackbar.dart';
import '../../../core/widgets/hisaab_snackbar_host.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../bloc/saved_notice_bloc.dart';
import '../bloc/saved_notice_event.dart';
import '../bloc/saved_notice_state.dart';
import 'saved_notice.dart';

/// Shows [SavedNotice] over [child] whenever the [SavedNoticeBloc] above it offers a new *Spent*
/// save (SPEC FR-PO-1), on the nearest [HisaabSnackbarHost] above it.
///
/// *Split* hands the entry to [onSplit]; *Undo* asks the bloc to delete it (and hide a category
/// the save made, FR-AD-9 AC-8), then announces
/// "Undone." or says "Couldn't save. Try again.".
class SavedNoticeListener extends StatelessWidget {
  /// Wraps [child], the page the notice shows over; [onSplit] opens the split sheet.
  const SavedNoticeListener({super.key, required this.onSplit, required this.child});

  final ValueChanged<Entry> onSplit;
  final Widget child;

  @override
  Widget build(BuildContext context) => BlocListener<SavedNoticeBloc, SavedNoticeState>(listener: _onState, child: child);

  void _onState(BuildContext context, SavedNoticeState state) {
    final AppLocalizations strings = AppLocalizations.of(context);
    switch (state) {
      case SavedNoticeIdle():
        return;
      case SavedNoticeUndoFailed():
        HisaabSnackbarHost.of(context).show(HisaabSnackbar(message: strings.couldntSave));
      case SavedNoticeUndone():
        SemanticsService.sendAnnouncement(View.of(context), strings.undone, Directionality.of(context));
      case SavedNoticeShown(:final Entry entry, :final Category category, :final bool made):
        final SavedNoticeBloc bloc = context.read<SavedNoticeBloc>();
        SavedNotice.show(
          context,
          entry: entry,
          category: category.labelIn(strings),
          onSplit: () => onSplit(entry),
          onUndo: () => bloc.add(SavedNoticeUndoRequested(entry, made: made)),
        );
    }
  }
}
