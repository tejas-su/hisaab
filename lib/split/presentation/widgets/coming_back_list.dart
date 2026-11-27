import 'package:material_ui/material_ui.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../bloc/coming_back_state.dart';
import '../split_copy.dart';
import 'coming_back_total.dart';
import 'person_row.dart';
import 'save_failed_line.dart';

/// The ready *Coming back* list (FR-PO-5): the total, one [PersonRow] per person largest first,
/// and "Tap a name when they pay you back."; or "Nobody owes you anything right now." when
/// [state] is empty. [onOpen] opens a person's slip; [categories] name shares without a note.
class ComingBackList extends StatelessWidget {
  const ComingBackList({super.key, required this.state, required this.categories, required this.onOpen});

  final ComingBackReady state;
  final Map<int, Category> categories;
  final ValueChanged<PersonBalance> onOpen;

  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(
    HisaabSpacing.gutter,
    HisaabSpacing.s,
    HisaabSpacing.gutter,
    HisaabSpacing.xxl,
  );

  @override
  Widget build(BuildContext context) {
    final TextStyle? caption = Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.ink2);
    final AppLocalizations strings = AppLocalizations.of(context);
    if (state.balances.isEmpty) {
      return ListView(padding: _padding, children: <Widget>[Text(strings.comingBackEmpty, style: caption), const SaveFailedLine()]);
    }
    final int count = state.balances.length;
    return ListView.builder(
      padding: _padding,
      itemCount: count + 2,
      itemBuilder: (BuildContext context, int index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsetsDirectional.only(bottom: HisaabSpacing.l),
            child: ComingBackTotal(total: state.total, people: count),
          );
        }
        if (index > count) {
          return Padding(
            padding: const EdgeInsetsDirectional.only(top: HisaabSpacing.s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[Text(strings.comingBackHint, style: caption), const SaveFailedLine()],
            ),
          );
        }
        final PersonBalance balance = state.balances[index - 1];
        return Padding(
          key: ValueKey<int>(balance.person.id),
          padding: const EdgeInsetsDirectional.only(bottom: HisaabSpacing.s),
          child: PersonRow(
            key: ValueKey<String>('coming-back-${balance.person.id}'),
            balance: balance,
            detail: context.owedDetail(balance, categories),
            onPressed: () => onOpen(balance),
          ),
        );
      },
    );
  }
}
