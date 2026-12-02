import 'package:material_ui/material_ui.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../../ledger/ledger.dart';

/// The card check's words on [BuildContext]: its tip and the sentence TalkBack reads for the block (SPEC BR-27,
/// FR-SE-1 AC-C1).
extension CardCheckCopy on BuildContext {
  /// The one tip for [check]; the part-payment tip names [card]'s own rate when it has one.
  String cardTip(CardCheck check, RecurringRule card) {
    final AppLocalizations strings = AppLocalizations.of(this);
    return switch (check.tip) {
      CardTip.late => strings.cardTipLate,
      CardTip.part => card.cardInterest.match(() => strings.cardTipPart, (CardInterest rate) => strings.cardTipPartRate(rate.percentText)),
      CardTip.highUse => strings.cardTipHighUse,
      CardTip.allGood => strings.cardTipAllGood,
    };
  }

  /// The whole block as one sentence: window, counts, limit used when known, then the tip.
  String cardCheckSpoken(CardCheck check, RecurringRule card) {
    final AppLocalizations strings = AppLocalizations.of(this);
    final String counts = strings.cardCheckSpoken(strings.cardCheckWindow(check.count), check.paidInFull, check.onTime, check.count);
    final String limit = check.limitUsedPercent.match(() => '', (int percent) => ' ${strings.cardCheckSpokenLimit(percent)}');
    return '$counts$limit ${cardTip(check, card)}';
  }
}
