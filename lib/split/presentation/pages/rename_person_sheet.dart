import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/widgets/hisaab_back_button.dart';
import '../../../core/widgets/signal_key.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../../../settings/settings.dart';
import '../bloc/coming_back_bloc.dart';
import '../bloc/coming_back_event.dart';
import '../bloc/coming_back_state.dart';
import '../widgets/name_field.dart';
import '../widgets/name_taken_line.dart';
import '../widgets/save_failed_line.dart';

/// *What's their name?* (FR-PO-6, D247): [person]'s name in a field, and a marigold *Save* that
/// renames them through the `ComingBackBloc` above it. The sheet closes once the rename lands; a
/// name someone else has says so and keeps the sheet open (E199). Open it with [show].
class RenamePersonSheet extends StatefulWidget {
  const RenamePersonSheet({super.key, required this.person});

  final Person person;

  /// The sheet's route name.
  static const String routeName = 'rename-person';

  /// Opens the sheet for [person] over [context], renaming through [bloc]. An earlier failed
  /// save's line is cleared first.
  static void show(BuildContext context, ComingBackBloc bloc, Person person) {
    bloc.add(const ComingBackSheetOpened());
    unawaited(
      Navigator.of(context).push(
        BillSheet.route(
          context,
          settings: const RouteSettings(name: routeName),
          builder: (BuildContext _) => BlocProvider<ComingBackBloc>.value(value: bloc, child: RenamePersonSheet(person: person)),
        ),
      ),
    );
  }

  @override
  State<RenamePersonSheet> createState() => _RenamePersonSheetState();
}

class _RenamePersonSheetState extends State<RenamePersonSheet> {
  late final TextEditingController _name = TextEditingController(text: widget.person.name);

  /// The name last sent, so a refusal names what was refused even after the field changes.
  String _sent = '';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    setState(() => _sent = _name.text.trim());
    context.read<ComingBackBloc>().add(ComingBackRenamed(widget.person, _name.text));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final bool blank = _name.text.trim().isEmpty;
    return BlocListener<ComingBackBloc, ComingBackState>(
      listenWhen: (ComingBackState previous, ComingBackState current) =>
          current.noticeShown is RenamedNotice && current.noticeShown != previous.noticeShown,
      listener: (BuildContext context, ComingBackState _) => Navigator.of(context).pop(),
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(
          HisaabSpacing.gutter,
          0,
          HisaabSpacing.gutter,
          HisaabSpacing.gutter + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const HisaabBackButton(),
                const SizedBox(width: HisaabSpacing.s),
                Expanded(child: Semantics(header: true, child: Text(strings.renamePersonQuestion, style: Theme.of(context).textTheme.titleLarge))),
              ],
            ),
            const SizedBox(height: HisaabSpacing.l),
            TextField(
              key: const ValueKey<String>('rename-person-field'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              inputFormatters: <TextInputFormatter>[LengthLimitingTextInputFormatter(NameField.maxLength)],
              onChanged: (String _) => setState(() {}),
              onSubmitted: (String _) => blank ? null : _save(),
              decoration: InputDecoration(labelText: strings.theirName),
            ),
            NameTakenLine(name: _sent),
            const SaveFailedLine(),
            const SizedBox(height: HisaabSpacing.l),
            SignalKey(key: const ValueKey<String>('rename-person-save'), label: strings.save, onPressed: blank ? null : _save),
          ],
        ),
      ),
    );
  }
}
