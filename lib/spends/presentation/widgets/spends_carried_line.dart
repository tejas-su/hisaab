import 'package:material_ui/material_ui.dart';

import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/money/money.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../month_story_copy.dart';

/// The Spends line that says what the cycle shown carried in from the cycles before it: "₹4,400
/// carried in from September." or "₹3,100 short, carried in from September." (SPEC FR-SP-4b, BR-26).
///
/// [carriedIn] is `CF`, below zero when short; at ₹0 nothing is drawn. [from] names the cycle
/// before as the switcher does. A full sentence with its own direction word, so it stands alone
/// on day 1 with no split card around it. TalkBack hears the amount spoken.
class SpendsCarriedLine extends StatelessWidget {
  const SpendsCarriedLine({super.key, required this.carriedIn, required this.from});

  final Money carriedIn;
  final String from;

  // why: a weekly label ("19 Oct – 25 Oct") reads as one name only when it never breaks.
  static const String _noBreakSpace = ' ';

  /// The sentence with each amount written by [amount], naming [from]; none at ₹0.
  static String? sentence(AppLocalizations strings, AmountWriter amount, Money carriedIn, String from) {
    if (carriedIn.isZero) {
      return null;
    }
    return carriedIn.isNegative
        ? strings.spendsCarriedShort(amount(Money.zero - carriedIn), from)
        : strings.spendsCarriedIn(amount(carriedIn), from);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final String? shown = sentence(strings, MonthStoryCopy.shown(context.money), carriedIn, from.replaceAll(' ', _noBreakSpace));
    if (shown == null) {
      return const SizedBox.shrink();
    }
    return Text(
      shown,
      semanticsLabel: sentence(strings, MonthStoryCopy.spoken(strings, context.money), carriedIn, from),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.ink2),
    );
  }
}
