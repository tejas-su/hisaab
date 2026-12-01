import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

import '../../../core/design/hisaab_dimensions.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/pay_cycle.dart';
import '../../../core/widgets/hisaab_chip.dart';
import '../../../core/widgets/top_bar_scroll_view.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../ledger/ledger.dart';
import '../../domain/entities/category_spend.dart';
import '../../domain/entities/insight.dart';
import '../../domain/entities/cycle_bar.dart';
import '../../domain/entities/month_story.dart';
import '../../domain/entities/spends_comparison.dart';
import '../../domain/entities/spends_overview.dart';
import '../bloc/spends_bloc.dart';
import '../bloc/spends_event.dart';
import '../bloc/spends_state.dart';
import '../cycle_label.dart';
import '../month_story_copy.dart';
import '../spends_graph_copy.dart';
import '../widgets/afford_card.dart';
import '../widgets/ask_ai_card.dart';
import '../widgets/card_pair.dart';
import '../widgets/cycle_switcher.dart';
import '../widgets/insights_card.dart';
import '../widgets/month_story_card.dart';
import '../widgets/month_story_row.dart';
import '../widgets/pace_card.dart';
import '../widgets/spends_card.dart';
import '../widgets/spends_empty_illustration.dart';
import '../widgets/months_strip_card.dart';
import '../widgets/spends_carried_line.dart';
import '../widgets/spends_split_card.dart';
import '../widgets/where_it_went_card.dart';

/// Spends: where a cycle's money went, its pace and a few insights (SPEC FR-SP).
///
/// Needs a [SpendsBloc] above it. [today] names cycles; [onSeeEntries] opens a cycle's
/// entries, optionally for one category (FR-SP-6); [onAskAi] opens Ask AI for a cycle (FR-SP-2);
/// [onOpenStory] opens the month story of the cycle so many cycles back (FR-SP-7). Without it the
/// story card and the slim row are not shown. [onAddIncome] opens Settings at *Money coming in*
/// from the split card when nothing came in (FR-SP-4b). [onAfford] opens *Can I afford it?*
/// from its card beside Ask AI, shown on any cycle once income is set up (FR-SP-9 AC-1); none hides it.
class SpendsPage extends StatelessWidget {
  const SpendsPage({super.key, required this.today, required this.onSeeEntries, required this.onAskAi, this.onOpenStory, this.onAddIncome, this.onAfford});

  final CalendarDate today;
  final void Function(PayCycle cycle, Option<int> categoryId) onSeeEntries;
  final ValueChanged<PayCycle> onAskAi;
  final ValueChanged<int>? onOpenStory;
  final VoidCallback? onAddIncome;

  /// Opens *Can I afford it?* (FR-SP-9); none hides its card.
  final VoidCallback? onAfford;

  @override
  Widget build(BuildContext context) => BlocBuilder<SpendsBloc, SpendsState>(
        builder: (BuildContext context, SpendsState state) => TopBarScrollView(
          bar: _header(context, state),
          fill: switch (state) {
            SpendsReady(:final SpendsOverview overview) when overview.isEmpty => const SpendsEmptyIllustration(),
            _ => null,
          },
          children: _content(context, state),
        ),
      );

  Widget _header(BuildContext context, SpendsState state) {
    final SpendsBloc bloc = context.read<SpendsBloc>();
    return Row(
      children: <Widget>[
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              header: true,
              child: Text(AppLocalizations.of(context).navSpends, style: Theme.of(context).textTheme.headlineSmall),
            ),
          ),
        ),
        if (state case SpendsReady(:final SpendsOverview overview)) ...<Widget>[
          const SizedBox(width: HisaabSpacing.m),
          CycleSwitcher(
            label: _label(context, overview.cycle),
            onEarlier: overview.canGoBack ? () => bloc.add(const SpendsEarlierPressed()) : null,
            onLater: overview.isCurrent ? null : () => bloc.add(const SpendsLaterPressed()),
          ),
        ],
      ],
    );
  }

  List<Widget> _content(BuildContext context, SpendsState state) => switch (state) {
        SpendsLoading() => const <Widget>[],
        SpendsFailed() => <Widget>[_failed(context)],
        SpendsReady(:final SpendsOverview overview, :final bool incomeSetUp) when overview.isEmpty => <Widget>[
            _nothingSpent(context, overview),
            ..._affordAlone(incomeSetUp: incomeSetUp),
            ..._storyDoor(context, overview),
          ],
        SpendsReady(:final SpendsOverview overview, :final bool limitsFailed, :final bool incomeSetUp) => <Widget>[
            _askAiDoors(context, overview, incomeSetUp: incomeSetUp),
            ..._storyDoor(context, overview),
            const SizedBox(height: HisaabSpacing.m),
            PaceCard(
              spent: overview.spent,
              pace: overview.pace,
              cycle: overview.cycle,
              showToday: overview.isCurrent,
              comparison: overview.comparison.map((SpendsComparison c) => _copy(context).comparison(c, overview.previous)).toNullable(),
            ),
            const SizedBox(height: HisaabSpacing.m),
            SpendsSplitCard(
              key: const ValueKey<String>('split-card'),
              split: overview.split,
              isRunning: overview.isCurrent,
              cycleLabel: _label(context, overview.cycle),
              isWeekly: overview.cycle.isWeek,
              carriedIn: overview.carriedIn,
              previousLabel: _label(context, overview.previous),
              onAddIncome: onAddIncome,
            ),
            const SizedBox(height: HisaabSpacing.m),
            WhereItWentCard(
              rows: overview.rows,
              cycleLabel: _label(context, overview.cycle),
              onSeeAll: () => onSeeEntries(overview.cycle, const Option<int>.none()),
              details: overview.details,
              changeOf: overview.comparison.isSome() ? (Money change) => _copy(context).rowChange(change, overview.previous) : null,
              onSeeCategory: (int categoryId) => onSeeEntries(overview.cycle, Option<int>.of(categoryId)),
            ),
            if (overview.insights.isNotEmpty) ...<Widget>[
              const SizedBox(height: HisaabSpacing.m),
              InsightsCard(
                insights: overview.insights,
                categories: <int, Category>{for (final CategorySpend row in overview.rows) row.category.id: row.category},
                previousCycle: _label(context, overview.previous),
                onSeeEntries: (int categoryId) => onSeeEntries(overview.cycle, Option<int>.of(categoryId)),
                onUseLimits: (LimitOffer offer) => context.read<SpendsBloc>().add(SpendsLimitsAccepted(offer)),
                limitsFailed: limitsFailed,
              ),
            ],
            ...overview.strip.match(
              () => const <Widget>[],
              (MonthsStrip strip) => <Widget>[
                const SizedBox(height: HisaabSpacing.m),
                MonthsStripCard(
                  key: const ValueKey<String>('months-strip'),
                  strip: strip,
                  copy: _copy(context),
                  shownCyclesBack: overview.cyclesBack,
                  onOpen: (int cyclesBack) => context.read<SpendsBloc>().add(SpendsCyclePicked(cyclesBack)),
                ),
              ],
            ),
          ],
      };

  /// Ask AI, with *Can I afford it?* beside or under it when it is offered (FR-SP-2, FR-SP-9 AC-1).
  Widget _askAiDoors(BuildContext context, SpendsOverview overview, {required bool incomeSetUp}) {
    final Widget askAi = AskAiCard(
      key: const ValueKey<String>('ask-ai-card'),
      cycleLabel: _label(context, overview.cycle),
      onPressed: () => onAskAi(overview.cycle),
    );
    final Widget? afford = _affordCard(incomeSetUp: incomeSetUp);
    return afford == null ? askAi : CardPair(first: askAi, second: afford);
  }

  /// The empty state has no Ask AI card (D151), so *Can I afford it?* sits under the sentence.
  List<Widget> _affordAlone({required bool incomeSetUp}) {
    final Widget? afford = _affordCard(incomeSetUp: incomeSetUp);
    return afford == null ? const <Widget>[] : <Widget>[const SizedBox(height: HisaabSpacing.m), afford];
  }

  // why: "whenever income is set up, on any cycle shown" (FR-SP-9 AC-1, D223), as the shortcut
  // asks; with no income at all, the check has no money to weigh.
  Widget? _affordCard({required bool incomeSetUp}) {
    final VoidCallback? open = onAfford;
    if (open == null || !incomeSetUp) {
      return null;
    }
    return AffordCard(key: const ValueKey<String>('afford-card'), onPressed: open);
  }

  SpendsGraphCopy _copy(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return SpendsGraphCopy(
      strings: strings,
      shown: MonthStoryCopy.shown(context.money),
      spoken: MonthStoryCopy.spoken(strings, context.money),
      locale: Localizations.localeOf(context).toString(),
      today: today,
    );
  }

  /// The month story's way in, directly below Ask AI (FR-SP-7 AC-1, AC-2): the card on a finished
  /// cycle with a story, or the slim row in the first days of a new cycle.
  List<Widget> _storyDoor(BuildContext context, SpendsOverview overview) {
    final ValueChanged<int>? open = onOpenStory;
    if (open == null) {
      return const <Widget>[];
    }
    final Widget? door = overview.story.match(
      () => overview.showsStoryRow
          ? MonthStoryRow(
              key: const ValueKey<String>('month-story-row'),
              previousLabel: _label(context, overview.previous),
              onPressed: () => open(1),
            )
          : null,
      (MonthStory story) => MonthStoryCard(
        key: const ValueKey<String>('month-story-card'),
        story: story,
        cycleLabel: _label(context, overview.cycle),
        onPressed: () => open(overview.cyclesBack),
      ),
    );
    return door == null ? const <Widget>[] : <Widget>[const SizedBox(height: HisaabSpacing.m), door];
  }

  /// The empty state: one sentence in one card, with no link (D151); the carried line under it
  /// when the cycle carried something in, since the split card is not shown (FR-SP-4b).
  Widget _nothingSpent(BuildContext context, SpendsOverview overview) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return SpendsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.nothingSpentIn(_label(context, overview.cycle), overview.isCurrent ? 'current' : 'past'),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.ink2),
          ),
          if (!overview.carriedIn.isZero) ...<Widget>[
            const SizedBox(height: HisaabSpacing.s),
            SpendsCarriedLine(carriedIn: overview.carriedIn, from: _label(context, overview.previous)),
          ],
        ],
      ),
    );
  }

  Widget _failed(BuildContext context) {
    final AppLocalizations strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(strings.loadFailed, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.ink2)),
        const SizedBox(height: HisaabSpacing.m),
        HisaabChip(label: strings.tryAgain, onPressed: () => context.read<SpendsBloc>().add(const SpendsLoadRequested())),
      ],
    );
  }

  String _label(BuildContext context, PayCycle cycle) =>
      CycleLabel.of(cycle, locale: Localizations.localeOf(context).toString(), today: today);
}
