import 'package:material_ui/material_ui.dart';

import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/hisaab_snackbar.dart';
import '../../../core/widgets/hisaab_snackbar_host.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../split_copy.dart';

/// The notice after a new *Spent* save: "Saved ₹2,400 to Food" with *Split* and *Undo*
/// (SPEC FR-PO-1, D229).
abstract final class SavedNotice {
  /// Shows the notice for [entry] in [category] on the nearest [HisaabSnackbarHost] above
  /// [context], for 4 s (with TalkBack on, until dismissed; D105). TalkBack hears the amount in
  /// words. [onSplit] opens the split sheet for [entry]; [onUndo] deletes it.
  static void show(
    BuildContext context, {
    required Entry entry,
    required String category,
    required VoidCallback onSplit,
    required VoidCallback onUndo,
  }) {
    final AppLocalizations strings = AppLocalizations.of(context);
    HisaabSnackbarHost.of(context).show(
      HisaabSnackbar(
        message: strings.savedTo(context.money.format(entry.amount), category),
        semanticsLabel: strings.savedToSpoken(context.spoken(entry.amount), category),
        secondAction: HisaabSnackbarAction(label: strings.split, onPressed: onSplit),
        action: HisaabSnackbarAction(label: strings.undo, onPressed: onUndo),
      ),
    );
  }
}
