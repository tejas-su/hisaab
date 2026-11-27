import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icons.dart';
import '../../../core/widgets/nudge_line_row.dart';
import '../../../habits/habits.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';

/// The missed-log line in Home's nudge slot, as a tappable `sunk` row: a neutral question glyph,
/// "Spent on Food today?", "Usually around 1 pm." and a chevron (SPEC FR-HO-3, D171). A tap
/// opens the Add tray carrying the habit. It shows no amount, has no ×, and is never marigold.
class MissedLogRow extends StatelessWidget {
  /// Creates the row for [line]; [onTap] opens the Add tray.
  const MissedLogRow({super.key, required this.line, required this.onTap});

  final MissedLog line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final String title = strings.missedLogTitle(line.category.labelIn(strings));
    final String body = strings.missedLogBody(
      UsualWords.hourWord(line.aroundHour, Localizations.localeOf(context).toString()),
    );
    return NudgeLineRow(
      // why: never the category's glyph: a Today row is "category glyph, name, amount",
      // and this one would read as a logged entry.
      glyph: AppIcons.questionLine,
      title: title,
      body: body,
      semanticLabel: '$title $body',
      semanticHint: strings.waitingOpensHint,
      onTap: onTap,
    );
  }
}
