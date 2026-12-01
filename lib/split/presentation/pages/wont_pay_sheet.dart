import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/hisaab_back_button.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../../../settings/settings.dart';
import '../bloc/coming_back_bloc.dart';
import '../bloc/coming_back_event.dart';
import '../bloc/coming_back_state.dart';
import '../split_copy.dart';
import '../widgets/save_failed_line.dart';
import '../widgets/slip_key.dart';

/// *Rahul won't pay?* (FR-PO-6): "The ₹1,500 becomes your own spending.", then the `sunk` *Count
/// it as mine*, which writes [balance] off through the `ComingBackBloc` above it and closes once
/// it is written, and the plain *Keep waiting*, which only closes. Open it with [show].
class WontPaySheet extends StatelessWidget {
  const WontPaySheet({super.key, required this.balance});

  final PersonBalance balance;

  /// The sheet's route name.
  static const String routeName = 'wont-pay';

  /// Opens the sheet for [balance] over [context], writing off through [bloc]. An earlier failed
  /// save's line is cleared first.
  static void show(BuildContext context, ComingBackBloc bloc, PersonBalance balance) {
    bloc.add(const ComingBackSheetOpened());
    unawaited(
      Navigator.of(context).push(
        BillSheet.route(
          context,
          settings: const RouteSettings(name: routeName),
          builder: (BuildContext _) => BlocProvider<ComingBackBloc>.value(value: bloc, child: WontPaySheet(balance: balance)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final String owed = context.money.format(balance.owed);
    return BlocListener<ComingBackBloc, ComingBackState>(
      listenWhen: (ComingBackState previous, ComingBackState current) =>
        current.noticeShown is WrittenOffNotice && current.noticeShown != previous.noticeShown,
      listener: (BuildContext context, ComingBackState _) => Navigator.of(context).pop(),
      child: SingleChildScrollView(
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
                Expanded(child: Semantics(header: true, child: Text(strings.wontPayTitle(balance.person.name), style: text.titleLarge))),
              ],
            ),
            const SizedBox(height: HisaabSpacing.m),
            Text(
              strings.wontPayBody(owed),
              semanticsLabel: strings.wontPayBodySpoken(context.spoken(balance.owed)),
              style: text.bodyLarge,
            ),
            const SaveFailedLine(),
            const SizedBox(height: HisaabSpacing.l),
            SlipKey(
              key: const ValueKey<String>('wont-pay-count'),
              label: strings.countAsMine,
              onPressed: () => context.read<ComingBackBloc>().add(ComingBackWrittenOff(balance)),
            ),
            const SizedBox(height: HisaabSpacing.s),
            SlipKey(
              key: const ValueKey<String>('wont-pay-wait'),
              label: strings.keepWaiting,
              plain: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

}
