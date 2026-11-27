import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/extensions/build_context_extensions.dart';
import '../../core/money/money.dart';
import '../../core/time/calendar_date.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../ledger/ledger.dart';

/// Words the paid-for-others screens share, read from a [BuildContext]'s locale and strings.
extension SplitCopy on BuildContext {
  /// [date] as "26 Oct" in the app's locale.
  String shortDate(CalendarDate date) =>
      DateFormat('d MMM', Localizations.localeOf(this).toString()).format(DateTime(date.year, date.month, date.day));

  /// [amount] for a screen reader, such as "1,500 rupees".
  String spoken(Money amount) => AppLocalizations.of(this).spokenAmount(money.digits(amount));

  /// What a share was for: the entry's note when it has one ("Movie"), else its category's name
  /// from [categories] ("Food"), else "Other".
  String owedName(ShareRecord record, Map<int, Category> categories) {
    final AppLocalizations strings = AppLocalizations.of(this);
    final String note = record.note?.trim() ?? '';
    if (note.isNotEmpty) {
      return note;
    }
    return categories[record.categoryId]?.labelIn(strings) ?? strings.categoryName('other');
  }

  /// A person's row detail, "Movie, Cab, Dinner · since 18 Oct": what they still owe for, oldest
  /// first and each name once, and the date of the oldest.
  String owedDetail(PersonBalance balance, Map<int, Category> categories) {
    final List<String> names = balance.items
        .where((OwedItem item) => !item.outstanding.isZero)
        .map((OwedItem item) => owedName(item.record, categories))
        .toSet()
        .toList();
    return AppLocalizations.of(this).comingBackRowDetail(names.join(', '), shortDate(balance.since));
  }
}
