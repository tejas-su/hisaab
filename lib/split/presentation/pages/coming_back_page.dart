import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/haptics.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/layout/window_class.dart';
import '../../../core/widgets/hisaab_back_button.dart';
import '../../../core/widgets/hisaab_chip.dart';
import '../../../core/widgets/hisaab_snackbar.dart';
import '../../../core/widgets/hisaab_snackbar_host.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../bloc/coming_back_bloc.dart';
import '../bloc/coming_back_event.dart';
import '../bloc/coming_back_state.dart';
import '../split_copy.dart';
import '../widgets/coming_back_list.dart';
import 'got_back_sheet.dart';
import 'person_sheet.dart';
import 'rename_person_sheet.dart';
import 'wont_pay_sheet.dart';

/// *Coming back* (FR-PO-5, FR-PO-6): who owes the user money, largest first. A row opens that
/// person's slip, which leads to *Got it back* or *Won't pay*; each save shows its snackbar here
/// with Undo for 4 s (with TalkBack it stays, D105).
///
/// Needs a `ComingBackBloc` above it. [categories] name shares without a note; [haptics] plays
/// the *Got it back* keypad.
class ComingBackPage extends StatelessWidget {
  const ComingBackPage({super.key, required this.categories, required this.haptics});

  final Map<int, Category> categories;
  final Haptics haptics;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leadingWidth: HisaabBackButton.leadingWidth,
      leading: const Padding(padding: HisaabBackButton.leadingPadding, child: HisaabBackButton()),
      titleSpacing: HisaabSpacing.s,
      title: Text(AppLocalizations.of(context).comingBackTitle),
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: LayoutBreakpoints.singlePaneMaxWidth),
          child: HisaabSnackbarHost(
            child: BlocConsumer<ComingBackBloc, ComingBackState>(
              listenWhen: (ComingBackState previous, ComingBackState current) =>
                  current.noticeShown != null && current.noticeShown != previous.noticeShown,
              listener: _offerUndo,
              builder: _body,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _body(BuildContext context, ComingBackState state) => switch (state) {
    ComingBackLoading() => const SizedBox.shrink(),
    ComingBackFailed() => _failed(context),
    final ComingBackReady ready => ComingBackList(state: ready, categories: categories, onOpen: (PersonBalance b) => _open(context, b)),
  };

  Widget _failed(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.all(HisaabSpacing.gutter),
      children: <Widget>[
        Text(strings.loadFailed, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.ink2)),
        const SizedBox(height: HisaabSpacing.m),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: HisaabChip(
            key: const ValueKey<String>('coming-back-retry'),
            label: strings.tryAgain,
            onPressed: () => context.read<ComingBackBloc>().add(const ComingBackLoadRequested()),
          ),
        ),
      ],
    );
  }

  void _open(BuildContext context, PersonBalance balance) {
    final ComingBackBloc bloc = context.read<ComingBackBloc>();
    PersonSheet.show(
      context,
      PersonSheet(
        balance: balance,
        categories: categories,
        onRename: () => RenamePersonSheet.show(context, bloc, balance.person),
        onGotBack: () => GotBackSheet.show(context, bloc, balance, haptics),
        onWontPay: () => WontPaySheet.show(context, bloc, balance),
      ),
    );
  }

  static void _offerUndo(BuildContext context, ComingBackState state) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final ComingBackBloc bloc = context.read<ComingBackBloc>();
    final HisaabSnackbar? snackbar = switch (state.noticeShown) {
      GotNotice(:final Payback payback, :final String name) => HisaabSnackbar(
        message: strings.gotFrom(context.money.format(payback.amount), name),
        semanticsLabel: strings.gotFromSpoken(context.spoken(payback.amount), name),
        action: HisaabSnackbarAction(label: strings.undo, onPressed: () => bloc.add(ComingBackGiveUndone(payback))),
      ),
      WrittenOffNotice(:final WriteOffOutcome outcome) => HisaabSnackbar(
        message: strings.countedAsYours(context.money.format(outcome.amount)),
        semanticsLabel: strings.countedAsYoursSpoken(context.spoken(outcome.amount)),
        action: HisaabSnackbarAction(label: strings.undo, onPressed: () => bloc.add(ComingBackWriteOffUndone(outcome))),
      ),
      RenamedNotice() || null => null,
    };
    if (snackbar != null) {
      HisaabSnackbarHost.of(context).show(snackbar);
    }
  }
}
