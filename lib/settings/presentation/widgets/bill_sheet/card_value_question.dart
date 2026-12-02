import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide State;

import '../../../../core/design/hisaab_dimensions.dart';
import '../../../../core/extensions/build_context_extensions.dart';
import '../../../../core/money/money.dart';
import '../../../../core/widgets/amount_display.dart';
import '../../../../core/widgets/hisaab_chip.dart';
import '../../../../core/widgets/keypad.dart';
import '../../../../core/widgets/shake.dart';
import '../../../../core/widgets/signal_key.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../../ledger/ledger.dart';
import '../../../../ledger/presentation/rule_glyph.dart';
import '../../bloc/bill_sheet_bloc.dart';
import '../../bloc/bill_sheet_event.dart';
import '../../bloc/bill_sheet_state.dart';
import 'pinned_bill_question.dart';

/// A card bill's *Card limit* or *Interest* question (SPEC FR-SE-1 AC-C3, AC-C4, D252): the pinned keypad, the
/// value typed (rupees, or hundredths of a percent that fill from the right), one line on where to find it, *Clear*
/// beside the value when one is set, and a full-width *Save*, off at 0.
class CardValueQuestion extends StatelessWidget {
  const CardValueQuestion({super.key, required this.state});

  final BillSheetReady state;

  bool get _isInterest => state.open == const Option<BillAnswer>.of(BillAnswer.cardInterest);

  bool get _isSet => _isInterest ? state.rule.cardInterest.isSome() : state.rule.cardLimit.isSome();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final BillSheetBloc bloc = context.read<BillSheetBloc>();
    final bool canSave = state.rupees > 0 && !state.saving;
    return PinnedBillQuestion(
      question: _isInterest ? strings.cardInterestQuestion : strings.cardLimitQuestion,
      name: state.rule.label,
      glyph: state.rule.glyph,
      caption: _isInterest ? strings.cardInterestHint : strings.cardLimitHint,
      saveFailed: state.saveFailed,
      figureExtent: _stacked(context) ? PinnedBillQuestion.stackedChipExtent(context) : PinnedBillQuestion.defaultFigureExtent,
      figure: _figure(context, bloc),
      controls: (BuildContext context, double keyHeight) => Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Keypad(
            keyHeight: keyHeight,
            onKey: (String key) => bloc.add(BillSheetKeyPressed(key)),
            onBackspace: () => bloc.add(const BillSheetBackspacePressed()),
            onClear: () => bloc.add(const BillSheetCleared()),
          ),
          const SizedBox(height: HisaabSpacing.m),
          SizedBox(
            width: double.infinity,
            child: SignalKey(
              key: const ValueKey<String>('card-value-save'),
              label: strings.save,
              semanticHint: canSave ? null : strings.typeAmountFirst,
              onPressed: canSave ? () => bloc.add(const BillSheetCardValueSaved()) : null,
            ),
          ),
        ],
      ),
    );
  }

  bool _stacked(BuildContext context) => _isSet && MediaQuery.textScalerOf(context).scale(1) >= PinnedBillQuestion.stackChipFrom;

  Widget _figure(BuildContext context, BillSheetBloc bloc) {
    final Widget value = _isInterest ? _rate(context) : AmountDisplay(amount: Money.fromMajor(state.rupees), rejections: state.rejections);
    if (!_isSet) {
      return value;
    }
    final AppLocalizations strings = AppLocalizations.of(context);
    final Widget clear = HisaabChip(
      key: const ValueKey<String>('card-value-clear'),
      label: strings.savingTargetClear,
      semanticLabel: _isInterest ? strings.cardInterestClearSpoken : strings.cardLimitClearSpoken,
      onSurface: true,
      onPressed: state.saving ? null : () => bloc.add(const BillSheetCardValueCleared()),
    );
    if (_stacked(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[value, const SizedBox(height: HisaabSpacing.s), clear]);
    }
    return Row(children: <Widget>[Expanded(child: value), const SizedBox(width: HisaabSpacing.s), clear]);
  }

  // why: the rate is typed in hundredths, so 3, 7, 5 shows 3.75% without a decimal key (D12, D252).
  Widget _rate(BuildContext context) => Shake(
        trigger: state.rejections,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            CardInterest.percentTextOf(state.rupees),
            key: const ValueKey<String>('card-interest-typed'),
            style: Theme.of(context).textTheme.displayMedium?.copyWith(color: context.colors.displayInk),
          ),
        ),
      );
}
