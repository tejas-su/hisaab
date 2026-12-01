import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/haptics.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/widgets/hisaab_back_button.dart';
import '../../../core/widgets/keypad.dart';
import '../../../core/widgets/pinned_keypad_body.dart';
import '../../../core/widgets/signal_key.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../../../settings/settings.dart';
import '../bloc/coming_back_bloc.dart';
import '../bloc/coming_back_event.dart';
import '../bloc/coming_back_state.dart';
import '../bloc/got_back_bloc.dart';
import '../bloc/got_back_event.dart';
import '../bloc/got_back_state.dart';
import '../widgets/got_back_figure.dart';
import '../widgets/save_failed_line.dart';

/// *How much did Rahul give?* (FR-PO-6): a keypad capped at what [balance] owes (E175), *All of
/// it*, the slot line and a marigold *Save*. Saving goes to the `ComingBackBloc` above it, and the
/// sheet closes once the payback is recorded. Open it with [show].
class GotBackSheet extends StatelessWidget {
  const GotBackSheet({super.key, required this.balance});

  final PersonBalance balance;

  /// The sheet's route name.
  static const String routeName = 'got-back';

  /// Opens the sheet for [balance] over [context], saving through [bloc]; [haptics] plays the keys.
  /// An earlier failed save's line is cleared first.
  static void show(BuildContext context, ComingBackBloc bloc, PersonBalance balance, Haptics haptics) {
    bloc.add(const ComingBackSheetOpened());
    unawaited(_push(context, bloc, balance, haptics));
  }

  static Future<void> _push(BuildContext context, ComingBackBloc bloc, PersonBalance balance, Haptics haptics) =>
    Navigator.of(context).push(
      BillSheet.route(
        context,
        settings: const RouteSettings(name: routeName),
        builder: (BuildContext _) => MultiBlocProvider(
          providers: <BlocProvider<Object?>>[
            BlocProvider<ComingBackBloc>.value(value: bloc),
            BlocProvider<GotBackBloc>(create: (BuildContext _) => GotBackBloc(owed: balance.owed, haptics: haptics)),
          ],
          child: GotBackSheet(balance: balance),
        ),
      ),
    );

  @override
  Widget build(BuildContext context) => BlocListener<ComingBackBloc, ComingBackState>(
    listenWhen: (ComingBackState previous, ComingBackState current) =>
        current.noticeShown is GotNotice && current.noticeShown != previous.noticeShown,
    listener: (BuildContext context, ComingBackState _) => Navigator.of(context).pop(),
    child: BlocBuilder<GotBackBloc, GotBackState>(builder: _keypad),
  );

  Widget _keypad(BuildContext context, GotBackState state) {
    final GotBackBloc bloc = context.read<GotBackBloc>();
    return PinnedKeypadBody(
      figureExtent: GotBackFigure.extent(context),
      lead: _lead(context),
      figure: GotBackFigure(state: state, onAll: () => bloc.add(const GotBackAllPressed())),
      controls: (BuildContext context, double keyHeight) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Keypad(
            keyHeight: keyHeight,
            onKey: (String key) => bloc.add(GotBackKeyPressed(key)),
            onBackspace: () => bloc.add(const GotBackBackspacePressed()),
            onClear: () => bloc.add(const GotBackCleared()),
          ),
          const SizedBox(height: HisaabSpacing.m),
          SignalKey(
            key: const ValueKey<String>('got-back-save'),
            label: AppLocalizations.of(context).save,
            semanticHint: state.canSave ? null : AppLocalizations.of(context).typeAmountFirst,
            onPressed: state.canSave ? () => context.read<ComingBackBloc>().add(ComingBackGiven(balance, state.typed)) : null,
          ),
        ],
      ),
    );
  }

  Widget _lead(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const HisaabBackButton(),
            const SizedBox(width: HisaabSpacing.s),
            Expanded(
              child: Semantics(header: true, child: Text(AppLocalizations.of(context).gotBackQuestion(balance.person.name), style: text.titleLarge)),
            ),
          ],
        ),
        const SaveFailedLine(),
        const SizedBox(height: HisaabSpacing.m),
      ],
    );
  }
}
