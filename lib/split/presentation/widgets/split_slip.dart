import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_icon.dart';
import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/bill_perforation.dart';
import '../../../core/widgets/bill_slip.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../bloc/split_state.dart';
import 'share_row.dart';

/// The entry drawn as the bill sheet's paper slip (FR-PO-3): its [category], date and paid amount,
/// then *You* and each picked person with their share, and what comes back.
///
/// Tapping a person's amount calls [onOpen] with their id; tapping the share being typed calls
/// [onClose].
class SplitSlip extends StatelessWidget {
  const SplitSlip({super.key, required this.state, required this.category, required this.onOpen, required this.onClose});

  final SplitEditing state;
  final String category;
  final ValueChanged<int> onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => BillSlip(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _head(context),
        const BillPerforation(),
        _you(context),
        ...state.picked.map((int id) => _person(context, id)).whereType<Widget>(),
        if (state.picked.isNotEmpty) ...<Widget>[const SizedBox(height: HisaabSpacing.s), _foot(context)],
      ],
    ),
  );

  Widget _head(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final String date = _shortDate(context, state.entry.date);
    final String paid = strings.spokenAmount(context.money.digits(state.paid));
    return Semantics(
      container: true,
      label: strings.splitSlipSpoken(category, date, paid),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(strings.splitSlipEyebrow(category, date).toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: HisaabSpacing.xs),
          AmountText(state.paid, style: Theme.of(context).textTheme.displaySmall?.copyWith(color: context.colors.displayInk)),
        ],
      ),
    );
  }

  Widget _you(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return ShareRow(
      key: const ValueKey<String>('split-row-you'),
      well: AppIcon(AppIcons.you, color: context.colors.displayInk, size: 18),
      name: strings.splitYou,
      detail: state.editing.isSome() ? strings.splitTakesDifference : strings.splitYourShare,
      amount: state.yourPart,
    );
  }

  Widget? _person(BuildContext context, int id) {
    final Person? person = state.personWith(id).toNullable();
    final EntryShare? share = state.shares.where((EntryShare s) => s.personId == id).firstOrNull;
    if (person == null || share == null) {
      return null;
    }
    final bool editing = state.editing.toNullable() == id;
    return ShareRow(
      key: ValueKey<String>('split-row-$id'),
      well: Text(person.name.characters.first.toUpperCase(), style: Theme.of(context).textTheme.titleMedium?.copyWith(color: context.colors.displayInk)),
      name: person.name,
      amount: share.amount,
      editing: editing,
      onPressed: editing ? onClose : () => onOpen(id),
    );
  }

  Widget _foot(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return Text(
      strings.comesBackToYou(context.money.format(state.othersPart)),
      semanticsLabel: strings.comesBackToYouSpoken(strings.spokenAmount(context.money.digits(state.othersPart))),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.displayInk2),
    );
  }

  static String _shortDate(BuildContext context, CalendarDate date) =>
      DateFormat('d MMM', Localizations.localeOf(context).toString()).format(DateTime(date.year, date.month, date.day));
}
