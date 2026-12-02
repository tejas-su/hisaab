import 'package:material_ui/material_ui.dart';

import '../../core/design/hisaab_dimensions.dart';
import '../../core/extensions/build_context_extensions.dart';
import '../../l10n/gen/app_localizations.dart';

/// Onboarding's note after the database was found damaged and set aside: what happened, with the
/// *Restore a backup* chip under it (SPEC FR-ON-1, D249).
class StartedFreshNote extends StatelessWidget {
  const StartedFreshNote({super.key, required this.restore});

  /// The *Restore a backup* chip the note points to.
  final Widget restore;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Text(
            AppLocalizations.of(context).startedFreshNote,
            key: const ValueKey<String>('started-fresh-note'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.ink),
          ),
          const SizedBox(height: HisaabSpacing.s),
          restore,
        ],
      );
}
