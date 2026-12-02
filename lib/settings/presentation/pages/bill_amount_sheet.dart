import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide State;

import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/widgets/amount_display.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/hisaab_chip.dart';
import '../../../core/widgets/keypad.dart';
import '../../../core/widgets/pinned_keypad_body.dart';
import '../../../core/widgets/signal_key.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../../../ledger/presentation/rule_glyph.dart';
import '../bloc/bill_amount_bloc.dart';
import '../bloc/bill_amount_event.dart';
import '../bloc/bill_amount_state.dart';
import '../widgets/bill_sheet/bill_question_frame.dart';
import '../widgets/bill_sheet/bill_sheet_copy.dart';
import '../widgets/bill_sheet/bill_wide_key.dart';
import 'bill_sheet.dart';

/// The bill amount sheet (D123): a waiting changing or card bill's keypad, prefilled with its
/// estimate, with *Save* and *Didn't go out this month*. Open it with [show].
///
/// A card bill has *Paid it all* and *Paid part of it* in place of *Save*, and asks "Paid by {date}?" when it is
/// entered after its due day; Back on that question returns to the keypad (BR-27, FR-HO-8 AC-9, AC-10).
class BillAmountSheet extends StatelessWidget {
  const BillAmountSheet({super.key});

  /// Opens the sheet for [bloc] over [context] and closes [bloc] once it is done. Completes after
  /// the exit animation with what was done, or [None] when it was closed with Back before a save.
  static Future<Option<BillAmountOutcome>> show(BuildContext context, BillAmountBloc bloc) async {
    final ModalBottomSheetRoute<void> route = BillSheet.route(
      context,
      builder: (BuildContext _) => BlocProvider<BillAmountBloc>.value(value: bloc, child: const BillAmountSheet()),
    );
    await Navigator.of(context).push(route);
    await route.completed;
    // why: Back during a save closes the sheet, but the write still lands; waiting for it keeps
    // its Undo.
    final BillAmountState last = _settled(bloc.state) ? bloc.state : await bloc.stream.firstWhere(_settled);
    unawaited(bloc.close());
    return last is BillAmountDone ? Option<BillAmountOutcome>.of(last.outcome) : const Option<BillAmountOutcome>.none();
  }

  static bool _settled(BillAmountState state) => state is! BillAmountEditing || !state.saving;

  @override
  Widget build(BuildContext context) => BlocConsumer<BillAmountBloc, BillAmountState>(
    listenWhen: (BillAmountState _, BillAmountState current) => current is BillAmountDone,
    listener: (BuildContext context, BillAmountState _) => Navigator.of(context).pop(),
    buildWhen: (BillAmountState _, BillAmountState current) => current is! BillAmountDone,
    builder: (BuildContext context, BillAmountState state) => state is BillAmountEditing ? _editing(context, state) : const SizedBox.shrink(),
  );

  Widget _editing(BuildContext context, BillAmountEditing state) => PopScope(
        canPop: state.askingOnTime.isNone(),
        onPopInvokedWithResult: (bool didPop, Object? _) {
          if (!didPop) {
            context.read<BillAmountBloc>().add(const BillAmountOnTimeBackPressed());
          }
        },
        child: state.askingOnTime.match(() => _keypad(context, state), (bool paidInFull) => _onTimeQuestion(context, state, paidInFull)),
      );

  Widget _onTimeQuestion(BuildContext context, BillAmountEditing state, bool paidInFull) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final BillAmountBloc bloc = context.read<BillAmountBloc>();
    final RecurringRule rule = state.occurrence.rule;
    final String date = context.shortDate(state.occurrence.date);
    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.fromSTEB(
        HisaabSpacing.gutter,
        0,
        HisaabSpacing.gutter,
        HisaabSpacing.gutter + MediaQuery.paddingOf(context).bottom,
      ),
      child: BillQuestionFrame(
        question: strings.billPaidByQuestion(date),
        name: rule.label,
        glyph: rule.glyph,
        figure: AmountText(Money.fromMajor(state.rupees), roll: false, style: Theme.of(context).textTheme.displaySmall),
        caption: paidInFull ? strings.billPaidAll : strings.billPaidPart,
        saveFailed: state.saveFailed,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(strings.billPaidLateHint(state.daysLate), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.ink2)),
            const SizedBox(height: HisaabSpacing.m),
            HisaabChip(
              key: const ValueKey<String>('bill-paid-on-time'),
              label: strings.billPaidByYes(date),
              expand: true,
              onSurface: true,
              onPressed: state.saving ? null : () => bloc.add(const BillAmountOnTimeAnswered(onTime: true)),
            ),
            const SizedBox(height: HisaabSpacing.s),
            HisaabChip(
              key: const ValueKey<String>('bill-paid-late'),
              label: strings.billPaidByNo(date),
              expand: true,
              onSurface: true,
              onPressed: state.saving ? null : () => bloc.add(const BillAmountOnTimeAnswered(onTime: false)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _keypad(BuildContext context, BillAmountEditing state) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final BillAmountBloc bloc = context.read<BillAmountBloc>();
    final RecurringRule rule = state.occurrence.rule;
    final TextStyle? line = Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.ink2);
    return PinnedKeypadBody(
      figure: AmountDisplay(amount: Money.fromMajor(state.rupees), rejections: state.rejections),
      lead: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.billAmountTitle(rule.label, context.shortDate(state.occurrence.date)),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: HisaabSpacing.m),
          Text(_caption(context, state), style: line),
          // why: a card bill must say why it isn't counted, or the user adds it twice (D123).
          if (rule.amountMode == AmountMode.card) Text(strings.billCardHint, style: line),
          if (state.saveFailed) Text(strings.couldntSave, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: HisaabSpacing.m),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: HisaabChip(
              key: const ValueKey<String>('bill-amount-skip'),
              label: strings.billDidntGoOut,
              onSurface: true,
              onPressed: state.saving ? null : () => bloc.add(const BillAmountSkipPressed()),
            ),
          ),
          const SizedBox(height: HisaabSpacing.m),
        ],
      ),
      controls: (BuildContext context, double keyHeight) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Keypad(
            keyHeight: keyHeight,
            onKey: (String key) => bloc.add(BillAmountKeyPressed(key)),
            onBackspace: () => bloc.add(const BillAmountBackspacePressed()),
            onClear: () => bloc.add(const BillAmountCleared()),
          ),
          const SizedBox(height: HisaabSpacing.m),
          if (rule.amountMode == AmountMode.card) ..._cardKeys(context, state) else
            SignalKey(
              key: const ValueKey<String>('bill-amount-save'),
              label: strings.save,
              onPressed: state.rupees > 0 && !state.saving ? () => bloc.add(const BillAmountSavePressed()) : null,
            ),
        ],
      ),
    );
  }

  // why: the answer is the save, so recording paid in full adds no tap to the bill (D250).
  static List<Widget> _cardKeys(BuildContext context, BillAmountEditing state) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final BillAmountBloc bloc = context.read<BillAmountBloc>();
    return <Widget>[
      SignalKey(
        key: const ValueKey<String>('bill-paid-all'),
        label: strings.billPaidAll,
        onPressed: state.rupees > 0 && !state.saving ? () => bloc.add(const BillAmountPaidPressed(paidInFull: true)) : null,
      ),
      const SizedBox(height: HisaabSpacing.s),
      BillWideKey(
        key: const ValueKey<String>('bill-paid-part'),
        label: strings.billPaidPart,
        icon: AppIcons.cardPartPaid,
        outlined: true,
        // why: BillWideKey has no off state; the bloc ignores the press at ₹0 or while saving.
        onPressed: () => bloc.add(const BillAmountPaidPressed(paidInFull: false)),
      ),
    ];
  }

  // why: before the first time there is no "last time"; the prefill is what was guessed at setup.
  static String _caption(BuildContext context, BillAmountEditing state) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return state.lastTime.match(
      () => strings.billAmountYourGuess(context.money.format(state.occurrence.rule.amount)),
      (Money last) => strings.billAmountLastTime(context.money.format(last)),
    );
  }
}
