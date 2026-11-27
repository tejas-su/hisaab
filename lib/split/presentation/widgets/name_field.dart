import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import 'add_name_chip.dart';

/// The *+ Name* chip, which opens a "Their name" field in its place (FR-PO-3).
///
/// Submitting calls [onSubmitted]; the field closes when [namesAdded] goes up, so a refused name
/// (blank, or no ₹1 left for them) keeps it open with the text kept. The field stops at
/// [maxLength] characters (E185).
class NameField extends StatefulWidget {
  const NameField({super.key, required this.namesAdded, required this.onSubmitted});

  /// How many names the bloc has taken so far.
  final int namesAdded;
  final ValueChanged<String> onSubmitted;

  /// The longest name (spec 4.5).
  static const int maxLength = 20;

  @override
  State<NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<NameField> {
  final TextEditingController _controller = TextEditingController();
  bool _open = false;

  @override
  void didUpdateWidget(NameField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.namesAdded != oldWidget.namesAdded) {
      _controller.clear();
      _open = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_open) {
      return AddNameChip(key: const ValueKey<String>('split-add-name'), onPressed: () => setState(() => _open = true));
    }
    return TextField(
      key: const ValueKey<String>('split-name-field'),
      controller: _controller,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.done,
      inputFormatters: <TextInputFormatter>[LengthLimitingTextInputFormatter(NameField.maxLength)],
      onSubmitted: widget.onSubmitted,
      decoration: InputDecoration(hintText: AppLocalizations.of(context).theirName),
    );
  }
}
