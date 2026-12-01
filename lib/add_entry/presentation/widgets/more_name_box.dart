import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icon.dart';
import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';

/// The quiet name box at the top of the *More* sheet: typing filters the sheet, and a name
/// that matches nothing can be saved (FR-AD-9 AC-8, D244). It is never focused on open, so
/// the sheet opens with the keyboard down, and a tap or drag anywhere else puts the keyboard away.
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
        onTapOutside: (PointerDownEvent _) => FocusScope.of(context).unfocus(),
        decoration: InputDecoration(
          // why: the box sits on the sheet's surface, where the theme's control fill vanishes.
          fillColor: context.colors.hairline,
          hintText: strings.moreNameHint,
          counterText: '',
          prefixIcon: const Padding(padding: EdgeInsetsDirectional.all(HisaabSpacing.m), child: AppIcon(AppIcons.search)),
        ),
      ),
    );
  }
}
