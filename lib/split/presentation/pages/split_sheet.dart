import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/widgets/keypad.dart';
import '../../../core/widgets/pinned_keypad_body.dart';
import '../../../core/widgets/signal_key.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../../../settings/settings.dart';
import '../bloc/split_bloc.dart';
import '../bloc/split_event.dart';
import '../bloc/split_state.dart';
import '../widgets/people_chips.dart';
import '../widgets/split_chips_body.dart';
import '../widgets/split_lead.dart';
import '../widgets/split_typed_share.dart';

/// The split sheet, "Who was it for?" (FR-PO-3): pick names for an even split, or tap a person's
/// amount to type their share. *Done* saves the split and closes it; it never adds an entry.
///
/// Open it with [show]. Back while a share is typed brings the chips back; otherwise it closes the
/// sheet with nothing saved.
class SplitSheet extends StatelessWidget {
  const SplitSheet({super.key, required this.category});

  /// The entry's category name, shown on the slip.
  final String category;

  /// The sheet's route name.
  static const String routeName = 'split';

  /// Starts [bloc] and opens the sheet over [context] in the bill sheet's route, with [category]
  /// on the slip. Completes after the exit animation and after a save still in flight, then closes
  /// [bloc].
  static Future<void> show(BuildContext context, SplitBloc bloc, {required String category}) async {
    bloc.add(const SplitStarted());
    final ModalBottomSheetRoute<void> route = BillSheet.route(
      context,
      builder: (BuildContext _) => BlocProvider<SplitBloc>.value(value: bloc, child: SplitSheet(category: category)),
      settings: const RouteSettings(name: routeName),
    );
    unawaited(Navigator.of(context).push(route));
    await route.completed;
    // why: Back during a save closes the sheet, but the write still lands; closing the bloc waits.
    if (bloc.state is SplitSaving) {
      await bloc.stream.firstWhere((SplitState state) => state is! SplitSaving);
    }
    unawaited(bloc.close());
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<SplitBloc, SplitState>(
    listenWhen: (SplitState _, SplitState current) => current is SplitSaved,
    listener: (BuildContext context, SplitState _) => Navigator.of(context).pop(),
    buildWhen: (SplitState _, SplitState current) => current is! SplitSaved,
    builder: (BuildContext context, SplitState state) => switch (state) {
      final SplitEditing editing => _editing(context, editing, saving: false),
      SplitSaving(:final SplitEditing editing) => _editing(context, editing, saving: true),
      SplitLoading() || SplitSaved() => const SizedBox.shrink(),
    },
  );

  Widget _editing(BuildContext context, SplitEditing state, {required bool saving}) {
    final SplitBloc bloc = context.read<SplitBloc>();
    final Widget lead = SplitLead(
      state: state,
      category: category,
      onOpen: (int id) => bloc.add(SplitAmountOpened(id)),
      onClose: () => bloc.add(const SplitAmountClosed()),
    );
    final Widget done = SignalKey(
      key: const ValueKey<String>('split-done'),
      label: AppLocalizations.of(context).done,
      onPressed: saving ? null : () => bloc.add(const SplitDonePressed()),
    );
    return PopScope(
      // why: Back while a share is typed brings the chips back rather than closing the sheet.
      canPop: state.editing.isNone(),
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          bloc.add(const SplitAmountClosed());
        }
      },
      child: state.editing.match(
        () => SplitChipsBody(lead: lead, chips: _chips(bloc, state), done: done),
        (int id) => _keypad(bloc, state, id, lead: lead, done: done),
      ),
    );
  }

  Widget _chips(SplitBloc bloc, SplitEditing state) => PeopleChips(
    people: state.people,
    picked: state.picked,
    rejections: state.rejections,
    namesAdded: state.namesAdded,
    onToggle: (int id) => bloc.add(SplitPersonToggled(id)),
    onName: (String name) => bloc.add(SplitNameAdded(name)),
  );

  Widget _keypad(SplitBloc bloc, SplitEditing state, int id, {required Widget lead, required Widget done}) =>
      PinnedKeypadBody(
        figureExtent: SplitTypedShare.extent,
        lead: lead,
        figure: SplitTypedShare(
          name: state.personWith(id).match(() => '', (Person p) => p.name),
          amount: state.shares.firstWhere((EntryShare s) => s.personId == id).amount,
          rejections: state.rejections,
        ),
        controls: (BuildContext context, double keyHeight) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Keypad(
              keyHeight: keyHeight,
              onKey: (String key) => bloc.add(SplitKeyPressed(key)),
              onBackspace: () => bloc.add(const SplitBackspacePressed()),
              onClear: () => bloc.add(const SplitShareCleared()),
            ),
            const SizedBox(height: HisaabSpacing.m),
            done,
          ],
        ),
      );
}
