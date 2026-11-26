import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../bloc/add_entry_bloc.dart';
import '../bloc/add_entry_event.dart';
import '../bloc/add_entry_state.dart';
import 'more_category_well.dart';
import 'own_categories_full_line.dart';
import 'tray_step_title.dart';

/// The *More* step: the user's own categories past the grid, oldest first, then *New* while
/// under the cap, as compact wells under a "Your own" heading in the icon picker's look
/// (FR-AD-9, D225). Tapping a well saves, as a grid tile does.
class MoreCategoriesStep extends StatelessWidget {
  const MoreCategoriesStep({super.key, required this.state});

  final AddEntryState state;

  static const int _columns = 4;
  static const double _gap = HisaabSpacing.s;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    final AddEntryBloc bloc = context.read<AddEntryBloc>();
    final AddEntryState current = state;
    final int? flashed = switch (current) {
      AddEntrySaving(:final int? categoryId) => categoryId,
      AddEntryFinished(:final int? categoryId) => categoryId,
      AddEntryEditing() => null,
    };
    final bool saving = current is! AddEntryEditing;
    final List<Widget> cells = <Widget>[
      for (final Category category in current.form.moreTiles)
        _tile(strings, category, flashed, saving ? null : () => bloc.add(AddEntryCategoryPicked(category.id))),
      if (current.form.canAddMore)
        MoreCategoryWell(
          key: const ValueKey<String>('new-category'),
          icon: AppIcons.add,
          label: strings.newCategoryTile,
          semanticLabel: strings.newCategory,
          onPressed: saving ? null : () => bloc.add(const AddEntryNewCategoryOpened()),
        ),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(HisaabSpacing.gutter, HisaabSpacing.m, HisaabSpacing.gutter, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TrayStepTitle(
            amount: current.form.amount,
            question: strings.whatWasItFor,
            backLabel: strings.backToCategories,
            onBack: () => bloc.add(const AddEntryBackPressed()),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(HisaabSpacing.xs, HisaabSpacing.m, HisaabSpacing.xs, HisaabSpacing.s),
            child: Semantics(
              header: true,
              child: Text(strings.ownCategoriesRule, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: context.colors.ink2)),
            ),
          ),
          for (int row = 0; row * _columns < cells.length; row++) ...<Widget>[
            if (row > 0) const SizedBox(height: _gap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int column = 0; column < _columns; column++) ...<Widget>[
                  if (column > 0) const SizedBox(width: _gap),
                  Expanded(child: row * _columns + column < cells.length ? cells[row * _columns + column] : const SizedBox.shrink()),
                ],
              ],
            ),
          ],
          if (!current.form.canAddMore) ...<Widget>[
            const SizedBox(height: HisaabSpacing.m),
            const OwnCategoriesFullLine(),
          ],
          if (current is AddEntryEditing && current.failed) ...<Widget>[
            const SizedBox(height: HisaabSpacing.m),
            Text(strings.couldntSave, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          ],
        ],
      ),
    );
  }

  Widget _tile(AppLocalizations strings, Category category, int? flashed, VoidCallback? onPressed) {
    final String label = category.labelIn(strings);
    return MoreCategoryWell(
      key: ValueKey<String>('tile-${category.key}'),
      icon: AppIcons.forKey(category.iconKey),
      label: label,
      semanticLabel: strings.saveToCategory(label),
      flashed: category.id == flashed,
      onPressed: onPressed,
    );
  }
}
