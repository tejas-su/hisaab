import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icon.dart';
import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';

/// The quiet name box at the top of the *More* sheet: typing filters the sheet, and a name
/// that matches nothing can be saved (FR-AD-9 AC-8, D226). It is never focused on open, so
/// the sheet opens with the keyboard down.
class MoreNameBox extends StatefulWidget {
  const MoreNameBox({super.key, required this.initial, required this.onChanged});

  /// The name typed so far, kept by the tray.
  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<MoreNameBox> createState() => _MoreNameBoxState();
}

class _MoreNameBoxState extends State<MoreNameBox> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return Semantics(
      label: strings.moreNameLabel,
      child: TextField(
        key: const ValueKey<String>('more-name'),
        controller: _controller,
        maxLength: OwnCategories.maxNameLength,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.search,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: strings.moreNameHint,
          counterText: '',
          prefixIcon: const Padding(padding: EdgeInsetsDirectional.all(HisaabSpacing.m), child: AppIcon(AppIcons.search)),
        ),
      ),
    );
  }
}
