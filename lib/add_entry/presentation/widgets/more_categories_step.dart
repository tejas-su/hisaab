import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design/app_icons.dart';
import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/signal_key.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../../domain/more_sheet.dart';
import '../bloc/add_entry_bloc.dart';
import '../bloc/add_entry_event.dart';
import '../bloc/add_entry_state.dart';
import 'more_category_well.dart';
import 'more_name_box.dart';
import 'new_category_icon_line.dart';
import 'own_categories_full_line.dart';
import 'tray_step_title.dart';

/// The *More* sheet: a quiet name box, then *Your own* past the grid, then the ready-made words
/// in the icon sheet's groups, as compact wells; one tap saves, making a word's category on
/// first use. Typing narrows it, and a name nothing matches can be saved (FR-AD-9 AC-8, D244).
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
    final EntryForm form = current.form;
    final Map<int, String> labels = <int, String>{for (final Category c in bloc.categories) c.id: c.labelIn(strings)};
    final MoreSheetContent content = MoreSheet.build(
      query: form.draftName,
      shown: form.tiles,
      extras: form.moreTiles,
      labelOf: (Category c) => c.labelIn(strings),
      wordOf: strings.categoryIconName,
    );
    final bool typing = form.draftName.trim().isNotEmpty && !content.full;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(HisaabSpacing.gutter, HisaabSpacing.m, HisaabSpacing.gutter, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TrayStepTitle(
            amount: form.amount,
            question: strings.whatWasItFor,
            backLabel: strings.backToCategories,
            onBack: () => bloc.add(const AddEntryBackPressed()),
          ),
          if (!content.full) ...<Widget>[
            const SizedBox(height: HisaabSpacing.m),
            MoreNameBox(initial: form.draftName, onChanged: (String typed) => bloc.add(AddEntryNewCategoryNameChanged(typed))),
          ],
          if (typing) ..._results(context, strings, content.results, labels) else ..._browse(context, strings, content, labels),
          if (content.full) ...<Widget>[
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

  List<Widget> _browse(BuildContext context, AppLocalizations strings, MoreSheetContent content, Map<int, String> labels) => <Widget>[
        if (content.yours.isNotEmpty) ...<Widget>[
          _heading(context, strings.ownCategoriesRule),
          _wells(<Widget>[for (final Category c in content.yours) _choice(context, strings, MoreCategoryChoice(c), labels)]),
        ],
        for (final (String group, List<MoreWordChoice> words) in content.words) ...<Widget>[
          _heading(context, strings.categoryIconGroup(group)),
          _wells(<Widget>[for (final MoreWordChoice word in words) _choice(context, strings, word, labels)]),
        ],
      ];

  List<Widget> _results(BuildContext context, AppLocalizations strings, List<MoreWell> results, Map<int, String> labels) {
    final List<MoreWell> picks = results.where((MoreWell w) => w is! MoreSaveTyped).toList();
    final MoreSaveTyped? typed = results.whereType<MoreSaveTyped>().firstOrNull;
    return <Widget>[
      const SizedBox(height: HisaabSpacing.m),
      _wells(<Widget>[for (final MoreWell well in picks) _choice(context, strings, well, labels)]),
      for (final MoreCategoryChoice(:Category category, :String? via) in picks.whereType<MoreCategoryChoice>())
        if (via != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: HisaabSpacing.s),
            child: Text(
              strings.wordIsInCategory(via, category.labelIn(strings)),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.ink2),
            ),
          ),
      if (typed != null) ...<Widget>[
        const SizedBox(height: HisaabSpacing.m),
        NewCategoryIconLine(form: state.form, labels: labels),
        const SizedBox(height: HisaabSpacing.s),
        SignalKey(
          key: const ValueKey<String>('save-typed'),
          label: strings.saveInCategory(typed.name),
          onPressed: state is AddEntryEditing ? () => context.read<AddEntryBloc>().add(AddEntryNewCategorySaved(labels)) : null,
        ),
      ],
    ];
  }

  Widget _heading(BuildContext context, String text) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(HisaabSpacing.xs, HisaabSpacing.m, HisaabSpacing.xs, HisaabSpacing.s),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: context.colors.ink2)),
        ),
      );

  Widget _wells(List<Widget> cells) => Column(
        children: <Widget>[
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
        ],
      );

  Widget _choice(BuildContext context, AppLocalizations strings, MoreWell well, Map<int, String> labels) {
    final AddEntryBloc bloc = context.read<AddEntryBloc>();
    final AddEntryState current = state;
    final bool saving = current is! AddEntryEditing;
    final int? flashed = switch (current) {
      AddEntrySaving(:final int? categoryId) => categoryId,
      AddEntryFinished(:final int? categoryId) => categoryId,
      AddEntryEditing() => null,
    };
    return switch (well) {
      MoreCategoryChoice(:final Category category) => MoreCategoryWell(
          key: ValueKey<String>('tile-${category.key}'),
          icon: AppIcons.forKey(category.iconKey),
          label: category.labelIn(strings),
          semanticLabel: strings.saveToCategory(category.labelIn(strings)),
          flashed: category.id == flashed,
          onPressed: saving ? null : () => bloc.add(AddEntryCategoryPicked(category.id)),
        ),
      MoreWordChoice(:final String iconKey, :final String word) => MoreCategoryWell(
          key: ValueKey<String>('word-$iconKey'),
          icon: AppIcons.forKey(iconKey),
          label: word,
          semanticLabel: strings.saveToCategory(word),
          onPressed: saving ? null : () => bloc.add(AddEntryReadyMadePicked(iconKey: iconKey, word: word, labels: labels)),
        ),
      MoreSaveTyped() => const SizedBox.shrink(),
    };
  }
}
