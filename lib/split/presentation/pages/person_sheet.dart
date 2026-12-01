import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/widgets/hisaab_back_button.dart';
import '../../../core/widgets/signal_key.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../../../settings/settings.dart';
import '../widgets/person_slip.dart';
import '../widgets/rename_person_button.dart';
import '../widgets/slip_key.dart';

/// One person's sheet on *Coming back* (FR-PO-6): their name with a pencil to rename them, their slip,
/// the marigold *Got it back* key and the `sunk` *Won't pay* key. Each closes the sheet and calls
/// [onRename], [onGotBack] or [onWontPay], which open the next sheet. Open it with [show].
class PersonSheet extends StatelessWidget {
  const PersonSheet({
    super.key,
    required this.balance,
    required this.categories,
    required this.onRename,
    required this.onGotBack,
    required this.onWontPay,
  });

  final PersonBalance balance;
  final Map<int, Category> categories;
  final VoidCallback onRename;
  final VoidCallback onGotBack;
  final VoidCallback onWontPay;

  /// The sheet's route name.
  static const String routeName = 'person';

  /// Opens [sheet] over [context] in the bill sheet's route.
  static void show(BuildContext context, PersonSheet sheet) => unawaited(
    Navigator.of(context).push(BillSheet.route(context, builder: (BuildContext _) => sheet, settings: const RouteSettings(name: routeName))),
  );

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.fromSTEB(
        HisaabSpacing.gutter,
        0,
        HisaabSpacing.gutter,
        HisaabSpacing.gutter + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const HisaabBackButton(),
              const SizedBox(width: HisaabSpacing.s),
              Expanded(child: Semantics(header: true, child: Text(balance.person.name, style: Theme.of(context).textTheme.titleLarge))),
              RenamePersonButton(
                key: const ValueKey<String>('person-rename'),
                name: balance.person.name,
                onPressed: () => _then(context, onRename),
              ),
            ],
          ),
          const SizedBox(height: HisaabSpacing.m),
          PersonSlip(balance: balance, categories: categories),
          const SizedBox(height: HisaabSpacing.l),
          SignalKey(key: const ValueKey<String>('person-got-back'), label: strings.gotItBack, onPressed: () => _then(context, onGotBack)),
          const SizedBox(height: HisaabSpacing.s),
          SlipKey(key: const ValueKey<String>('person-wont-pay'), label: strings.wontPay, onPressed: () => _then(context, onWontPay)),
        ],
      ),
    );
  }

  static void _then(BuildContext context, VoidCallback next) {
    Navigator.of(context).pop();
    next();
  }
}
