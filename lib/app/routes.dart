import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';

import '../add_entry/add_entry.dart';
import '../ask_ai/ask_ai.dart';
import '../backup/backup.dart';
import '../core/design/haptics.dart';
import '../core/errors/failure.dart';
import '../core/notifications/bill_reminders.dart';
import '../core/time/calendar_date.dart';
import '../core/time/clock.dart';
import '../core/time/pay_cycle.dart';
import '../core/update/app_updater.dart';
import '../core/usecases/use_case.dart';
import '../core/widgets/hisaab_snackbar_host.dart';
import '../fix/fix.dart';
import '../habits/habits.dart';
import '../home/home.dart';
import '../l10n/gen/app_localizations.dart';
import '../ledger/ledger.dart';
import '../onboarding/onboarding.dart';
import '../settings/settings.dart';
import '../shortcuts/shortcuts.dart';
import '../spends/spends.dart';
import '../split/split.dart';
import 'bloc/reminders_bloc.dart';
import 'bloc/reminders_event.dart';
import 'bloc/reminders_state.dart';
import 'bloc/update_bloc.dart';
import 'bloc/update_event.dart';
import 'main_screen.dart';
import 'shell_destination.dart';
import 'widgets/shell_destination_host.dart';
import 'widgets/shortcut_launch_listener.dart';
import 'widgets/started_fresh_note.dart';
import 'widgets/midnight_listener.dart';
import 'widgets/resume_listener.dart';
import 'widgets/update_ready_listener.dart';

/// Builds every screen with its Bloc and dependencies: the app's composition root for UI.
abstract final class AppRoutes {
  /// Onboarding; [onFinished] runs once everything is saved, and [onRestored] once a backup from
  /// another phone is brought back instead (FR-ON-1, D139). [startedFresh] adds the note that the
  /// damaged data was set aside, above *Restore a backup* (D249).
  static Widget onboarding(GetIt getIt, {required VoidCallback onFinished, required VoidCallback onRestored, bool startedFresh = false}) =>
      MultiBlocProvider(
        providers: <BlocProvider<Object?>>[
          BlocProvider<OnboardingBloc>(
            create: (BuildContext _) => OnboardingBloc(
              drafts: getIt<OnboardingDraftRepository>(),
              completeOnboarding: getIt<CompleteOnboarding>(),
              haptics: getIt<Haptics>(),
            )..add(const OnboardingStarted()),
          ),
          BlocProvider<YourHisaabBloc>(
            create: (BuildContext _) => YourHisaabBloc(
              backups: getIt<BackupRepository>(),
              clock: getIt<Clock>(),
              haptics: getIt<Haptics>(),
              fromOnboarding: true,
            ),
          ),
        ],
        // why: onboarding is where every widget, tile or shortcut tap lands until it is done (E51).
        child: ShortcutLaunchListener(
          onLaunch: (LaunchAction _) {},
          child: HisaabSnackbarHost(
            child: OnboardingPage(onFinished: onFinished, restore: _restoreOffer(onRestored, startedFresh: startedFresh)),
          ),
        ),
      );

  static Widget _restoreOffer(VoidCallback onRestored, {required bool startedFresh}) {
    final Widget chip = RestoreBackupChip(onRestored: onRestored);
    return startedFresh ? StartedFreshNote(restore: chip) : chip;
  }

  /// Home and Spends; [assemble] plays the blocks entrance once. [onDataReplaced] reloads the app
  /// after a restore, an undo or *Delete everything* in Settings (D139).
  static Widget main(GetIt getIt, {required VoidCallback onDataReplaced, bool assemble = false}) => ShellDestinationHost(
        builder: (ValueNotifier<ShellDestination> destination) => _main(getIt, destination, onDataReplaced: onDataReplaced, assemble: assemble),
      );

  static Widget _main(GetIt getIt, ValueNotifier<ShellDestination> destination, {required VoidCallback onDataReplaced, required bool assemble}) =>
      MultiBlocProvider(
        providers: <BlocProvider<Object?>>[
          BlocProvider<HomeBloc>(
            create: (BuildContext _) => HomeBloc(
              getCycleSummary: getIt<GetCycleSummary>(),
              postDueRecurring: getIt<PostDueRecurring>(),
              getDueSoonBill: getIt<GetDueSoonBill>(),
              ledger: getIt<LedgerRepository>(),
              recurring: getIt<RecurringRepository>(),
              categories: getIt<CategoryRepository>(),
              deleteEntry: getIt<DeleteEntry>(),
              restoreEntry: getIt<RestoreEntry>(),
              deleteBill: getIt<DeleteBill>(),
              restoreBill: getIt<RestoreBill>(),
              undoBillAmount: getIt<UndoBillAmount>(),
              unskipBill: getIt<UnskipBillOccurrence>(),
              haptics: getIt<Haptics>(),
              settings: getIt<BudgetSettingsRepository>(),
              getSetAside: getIt<GetSetAside>(),
              pinCarryStart: getIt<PinCarryStart>(),
            )..add(const HomeLoadRequested()),
          ),
          BlocProvider<RemindersBloc>(
            create: (BuildContext _) => RemindersBloc(
              preferences: getIt<AppPreferencesRepository>(),
              arm: getIt<ArmBillReminders>(),
              armNudges: getIt<ArmNudges>(),
              reminders: getIt<BillReminders>(),
              getCycleSummary: getIt<GetCycleSummary>(),
              ledger: getIt<LedgerRepository>(),
              recurring: getIt<RecurringRepository>(),
            )..add(const RemindersStarted()),
          ),
          BlocProvider<SpendsBloc>(
            create: (BuildContext _) => SpendsBloc(
              getOverview: getIt<GetSpendsOverview>(),
              applyLimits: getIt<ApplySuggestedLimits>(),
              isIncomeSetUp: getIt<IsIncomeSetUp>(),
              ledger: getIt<LedgerRepository>(),
              haptics: getIt<Haptics>(),
            )..add(const SpendsLoadRequested()),
          ),
          // why: the sheet's own bloc closes with the sheet; the Undo of *Start saving* outlives it on
          // Spends (FR-SP-9 AC-6), as FixUndoBloc does in Settings (D179).
          BlocProvider<AffordUndoBloc>(
            create: (BuildContext _) => AffordUndoBloc(undo: getIt<UndoStartSaving>(), haptics: getIt<Haptics>()),
          ),
          BlocProvider<HomeLinesBloc>(
            // why: a cold start is an evaluation point (D170); the bloc latches it until Home is ready.
            create: (BuildContext _) =>
                HomeLinesBloc(
              markAsked: getIt<MarkMissedLogAsked>(),
              clock: getIt<Clock>(),
              haptics: getIt<Haptics>(),
              settings: getIt<BudgetSettingsRepository>(),
              recurring: getIt<RecurringRepository>(),
            )..add(const HomeLinesPointReached()),
          ),
          BlocProvider<HabitsBloc>(
            // why: the first load must start with the screen. A lazy provider builds its bloc on the
            // first read; were that the first Add tap, that tray's first frame would have no pill
            // (FR-AD-10 AC-1).
            lazy: false,
            create: (BuildContext _) => HabitsBloc(
              getIndex: getIt<GetHabitIndex>(),
              undoAdd: getIt<UndoUsualAdd>(),
              ledger: getIt<LedgerRepository>(),
            )..add(const HabitsLoadRequested()),
          ),
          // why: one instance feeds Home's coming-back line, the Settings row and the page, so a
          // payback recorded on the page shows on the line without a reload (FR-PO-4, FR-PO-5).
          BlocProvider<ComingBackBloc>(
            create: (BuildContext _) => ComingBackBloc(
              get: getIt<GetComingBack>(),
              giveBack: getIt<GiveBack>(),
              undoGiveBack: getIt<UndoGiveBack>(),
              writeOff: getIt<WriteOff>(),
              undoWriteOff: getIt<UndoWriteOff>(),
              renamePerson: getIt<RenamePerson>(),
              ledger: getIt<LedgerRepository>(),
              haptics: getIt<Haptics>(),
            )..add(const ComingBackLoadRequested()),
          ),
          // why: not lazy, so Play is asked on each cold start past onboarding, not on a first tap (D248).
          BlocProvider<UpdateBloc>(
            lazy: false,
            create: (BuildContext _) =>
                UpdateBloc(updater: getIt<AppUpdater>(), preferences: getIt<AppPreferencesRepository>())..add(const UpdateStarted()),
          ),
          // why: the tray's own bloc closes with the tray; the notice's Undo outlives it (FR-PO-1).
          BlocProvider<SavedNoticeBloc>(
            create: (BuildContext _) => SavedNoticeBloc(
              deleteEntry: getIt<DeleteEntry>(),
              setHidden: getIt<SetCategoryHidden>(),
              haptics: getIt<Haptics>(),
            ),
          ),
        ],
        child: Builder(
          // why: a tapped reminder opens Home, then its bill; a resume re-arms them (spec §6).
          builder: (BuildContext context) => BlocListener<RemindersBloc, RemindersState>(
            listener: (BuildContext context, RemindersState state) => _openReminded(context, getIt, state),
            child: ShortcutLaunchListener(
              onLaunch: (LaunchAction action) => followLaunch(context, getIt, action, destination: destination),
              child: ResumeListener(
              onResume: () {
                // why: a resume is an evaluation point; the habits are read as they are at that instant.
                context.read<HomeLinesBloc>().add(const HomeLinesPointReached());
                context.read<RemindersBloc>().add(const RemindersArmRequested());
                context.read<HabitsBloc>().add(const HabitsLoadRequested());
              },
              // why: a habit index is for one day (BR-17); the app may stay open past midnight.
              child: MidnightListener(
                clock: getIt<Clock>(),
                onNewDay: () {
                  context.read<HabitsBloc>().add(const HabitsLoadRequested());
                  context.read<HomeLinesBloc>().add(const HomeLinesMidnight());
                },
                child: HomeLinesDriver(
                clock: getIt<Clock>(),
                child: MainScreen(
                clock: getIt<Clock>(),
                destination: destination,
                missedLogSlot: (BuildContext context) => MissedLogSlot(onTap: (MissedLog line) => _openMissedLog(context, getIt, line)),
                onFixMyNumber: () => openFixFromHome(context, getIt),
                installLineSlot: (BuildContext context) => InstallLineSlot(onTap: () => _openInstallLine(context, getIt)),
                reachedLineSlot: (BuildContext context) =>
                    ReachedLineSlot(onOpenBill: (RecurringRule rule) => _openBillFromHome(context, getIt, rule)),
                comingBackSlot: (BuildContext _) => ComingBackSlot(onOpen: () => openComingBack(context, getIt)),
                assemble: assemble,
                wrapPrimary: (Widget page) => UsualAddedNotice(
                  onSplit: (Entry entry) => openSplit(context, getIt, entry),
                  child: SavedNoticeListener(
                    onSplit: (Entry entry) => openSplit(context, getIt, entry),
                    child: UpdateReadyListener(child: page),
                  ),
                ),
                wrapSpends: (Widget page) => AffordUndoListener(child: page),
                onAfford: () => openAfford(context, getIt),
                onAdd: (EntryKind kind) => openAddTray(context, getIt, kind: kind),
                onEdit: (Entry entry) => openAddTray(context, getIt, editing: Option<Entry>.of(entry)),
                onOpenSettings: () async {
                  final HomeBloc home = context.read<HomeBloc>();
                  final HabitsBloc habits = context.read<HabitsBloc>();
                  final RemindersBloc reminders = context.read<RemindersBloc>();
                  final ComingBackBloc comingBack = context.read<ComingBackBloc>();
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (BuildContext _) => settings(
                        getIt,
                        comingBack: comingBack,
                        onDataReplaced: onDataReplaced,
                        onNudgeChanged: () => reminders.add(const RemindersArmRequested()),
                      ),
                    ),
                  );
                  // why: a restore, its undo or Delete everything in Settings rebuilt this screen
                  // with new blocs that load for themselves (D139), and closed these.
                  if (!context.mounted) {
                    return;
                  }
                  // why: category edits (D138) don't pass through the ledger or rules streams Home
                  // listens to, so Home re-reads on the way back; the Add tray takes its tiles from it.
                  home.add(const HomeLoadRequested());
                  // why: neither do a category hidden or a usual forgotten there (FR-SE-2 AC-6).
                  habits.add(const HabitsLoadRequested());
                  // why: and the nudges name those habits and categories (BR-22.3), so they re-arm too.
                  reminders.add(const RemindersArmRequested());
                },
                onOpenBill: (RecurringRule rule) => _openBillFromHome(context, getIt, rule),
                onEnterBill: (Occurrence occurrence) => enterBill(context, getIt, occurrence),
                onAskAi: (PayCycle cycle) => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (BuildContext _) => askAi(getIt, cycle: cycle)),
                ),
                onOpenStory: (int cyclesBack) => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (BuildContext _) => monthStory(getIt, cyclesBack: cyclesBack)),
                ),
                onSeeEntries: (PayCycle cycle, Option<int> categoryId) => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext _) => entries(
                      getIt,
                      cycle: cycle,
                      categoryId: categoryId,
                      onEdit: (Entry entry) => openAddTray(context, getIt, editing: Option<Entry>.of(entry)),
                    ),
                  ),
                ),
                ),
                ),
              ),
            ),
            ),
          ),
        ),
      );

  /// Opens the Add tray from the missed-log line, carrying its habit so *your usual* shows
  /// outside its window (FR-HO-3 AC-2). Whatever the tray did, the line goes once it has closed
  /// (AC-3).
  static Future<void> _openMissedLog(BuildContext context, GetIt getIt, MissedLog line) async {
    final HomeLinesBloc lines = context.read<HomeLinesBloc>();
    final RemindersBloc reminders = context.read<RemindersBloc>();
    // why: the line goes as the tray closes, taking this context with it; the navigator stays.
    final NavigatorState navigator = Navigator.of(context);
    bool undoShowing = false;
    try {
      undoShowing = await openAddTray(
        context,
        getIt,
        carry: Option<UsualSpend>.of(UsualSpend(category: line.category, amount: line.amount)),
      );
    } finally {
      // why: the app may be torn down with the tray still open; the bloc is closed with it.
      if (!lines.isClosed) {
        lines.add(const HomeLinesTrayClosed());
      }
    }
    // why: the sheet's barrier would cover the 4 s Undo of a pill add (FR-AD-10); the choice stays
    // unanswered, so the ask comes with the next tap on the line.
    if (navigator.mounted && !undoShowing) {
      await offerNudge(navigator.context, getIt, reminders);
    }
  }

  /// Asks "Remind you about this each day?" the first time the missed-log line was tapped, once the
  /// Add tray has closed (BR-22.8, FR-SE-7 AC-4). Either answer is stored and never asked again; a
  /// refused permission shows its line (E122). The nudges are re-armed after an answer.
  static Future<void> offerNudge(BuildContext context, GetIt getIt, RemindersBloc reminders) async {
    final bool ask = (await getIt<ShouldAskNudge>()(const NoParams()).run()).getOrElse((Failure _) => false);
    if (!ask || !context.mounted) {
      return;
    }
    final Option<bool> answer = await NudgeAskSheet.show(context);
    if (answer case Some(:final bool value)) {
      final bool on = (await getIt<AnswerNudge>()(value).run()).getOrElse((Failure _) => false);
      if (!reminders.isClosed) {
        reminders.add(const RemindersArmRequested());
      }
      // why: a refused permission is otherwise silent, and the ask never comes back (E122).
      if (value && !on && context.mounted) {
        await NudgeAskSheet.showRefused(context);
      }
    }
  }

  /// Follows a widget, tile or shortcut tap on Home (widget spec §8): Home for [LaunchAction.home]
  /// and [LaunchAction.setUp]; for [LaunchAction.add], the Add tray at the keypad, unless one is
  /// already open (an edit tray stays as it is, W6); for [LaunchAction.afford], Spends, with
  /// *Can I afford it?* up when income is set up, or the check already open kept as it is
  /// (FR-WG-9, E167). [destination] switches the screen in view.
  ///
  /// When the app was only just started, the tray waits for the habits and Home's figures, so
  /// *your usual* and the spend preview are in its first frame (FR-AD-10 AC-1, D154).
  static Future<void> followLaunch(
    BuildContext context,
    GetIt getIt,
    LaunchAction action, {
    ValueNotifier<ShellDestination>? destination,
  }) async {
    bool keptOpen = false;
    Navigator.of(context).popUntil((Route<void> route) {
      // why: an Add tap keeps an open tray and an afford tap an open check, with what was typed
      // (W6, E167); anything else goes back to the first route.
      keptOpen = _keeps(action, route.settings.name);
      return keptOpen || route.isFirst;
    });
    if (action == LaunchAction.afford) {
      return _followAfford(context, getIt, destination, checkOpen: keptOpen);
    }
    if (action != LaunchAction.add || keptOpen) {
      return;
    }
    await _settled(context.read<HabitsBloc>(), (HabitsState state) => state is! HabitsLoading);
    if (!context.mounted) {
      return;
    }
    await _settled(context.read<HomeBloc>(), (HomeState state) => state is! HomeLoading);
    if (context.mounted) {
      await openAddTray(context, getIt);
    }
  }

  static bool _keeps(LaunchAction action, String? routeName) => switch (action) {
        LaunchAction.add => routeName == AddEntryTray.routeName,
        LaunchAction.afford => routeName == AffordSheet.routeName,
        LaunchAction.home || LaunchAction.setUp => false,
      };

  static Future<void> _followAfford(
    BuildContext context,
    GetIt getIt,
    ValueNotifier<ShellDestination>? destination, {
    required bool checkOpen,
  }) async {
    destination?.value = ShellDestination.spends;
    if (checkOpen) {
      return;
    }
    // why: read fresh, with the same predicate as the Spends card, so the two never disagree;
    // with no income set up the check has no money to weigh (FR-SP-9 AC-1, FR-WG-9 AC-2, D223).
    final bool incomeSetUp = (await getIt<IsIncomeSetUp>()(const NoParams()).run()).getOrElse((Failure _) => false);
    if (incomeSetUp && context.mounted) {
      await openAfford(context, getIt);
    }
  }

  // why: a load that fails leaves the bloc loading; the tray then opens after a second without
  // the pill or preview rather than not at all.
  static Future<void> _settled<S>(BlocBase<S> bloc, bool Function(S) ready) async {
    if (ready(bloc.state)) {
      return;
    }
    await bloc.stream.firstWhere(ready).timeout(_settleLimit, onTimeout: () => bloc.state);
  }

  static const Duration _settleLimit = Duration(seconds: 1);


  /// Runs [open], a sheet over Home, with [home] holding its numbers until the sheet's exit has
  /// ended, so a write drains in view and not under the scrim (D91). Closes in a `finally`, so a
  /// thrown error can't leave Home frozen. Only for sheets opened from Home: Settings has no
  /// [HomeBloc] in scope.
  static Future<T> holdingHome<T>(HomeBloc home, Future<T> Function() open) async {
    home.add(const HomeTrayOpened());
    try {
      return await open();
    } finally {
      home.add(const HomeTrayClosed());
    }
  }

  /// Opens [rule]'s sheet over Home, from the due-soon row or the reached line (D118, FR-HO-3).
  static Future<void> _openBillFromHome(BuildContext context, GetIt getIt, RecurringRule rule) async {
    final HomeBloc home = context.read<HomeBloc>();
    // why: a change reloads Home through RecurringRepository.changes; a delete goes
    // through Home so its Undo shows there.
    switch (await holdingHome(home, () => openBillSheet(context, getIt, rule))) {
      case BillSheetDeleted(:final RecurringRule rule):
        home.add(HomeBillDeleteRequested(rule));
      case BillSheetUsed(:final UsedOutcome outcome):
        home.add(HomeUsedDone(outcome));
      case BillSheetBought(:final UsedOutcome outcome):
        home.add(HomeBoughtDone(outcome));
      case BillSheetUnchanged() || BillSheetChanged():
    }
  }

  /// Opens *Fix my number* from the install line (FR-HO-3). The line goes once the sheet has closed,
  /// and focus moves to Home's "Today" heading, since the opener is gone (FR-FX-6).
  static Future<void> _openInstallLine(BuildContext context, GetIt getIt) async {
    final HomeLinesBloc lines = context.read<HomeLinesBloc>();
    try {
      await openFixFromHome(context, getIt);
    } finally {
      // why: the app may be torn down with the sheet still open; the bloc is closed with it.
      if (!lines.isClosed) {
        lines.add(const HomeLinesTrayClosed());
      }
    }
  }

  /// Opens *Can I afford it?* over Spends (FR-SP-9). A saving *Start saving* wrote goes to the
  /// [AffordUndoBloc], so its Undo shows on Spends once the sheet has gone (AC-6).
  static Future<void> openAfford(BuildContext context, GetIt getIt) async {
    // why: a second tap before the sheet's first frame must not open a second sheet.
    if (ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    final AffordUndoBloc undo = context.read<AffordUndoBloc>();
    final Option<SavingStarted> started = await AffordSheet.show(
      context,
      AffordBloc(
        getInputs: getIt<GetAffordInputs>(),
        startSaving: getIt<StartSavingFor>(),
        clock: getIt<Clock>(),
        haptics: getIt<Haptics>(),
      ),
    );
    // why: the app may be rebuilt while the sheet is up (a restore), closing this bloc with it.
    if (!undo.isClosed) {
      started.map((SavingStarted saving) => undo.add(AffordUndoOffered(saving)));
    }
  }

  /// Opens *Fix my number* over Home from its foot row (FR-FX-1). Home holds its numbers until the
  /// sheet has gone, so the hero rolls in view; the outcome goes through Home so its Undo shows there
  /// and `success` fires as the hero rolls (FR-FX-5 AC-2). The tap itself is a `tick`.
  static Future<void> openFixFromHome(BuildContext context, GetIt getIt) async {
    final HomeBloc home = context.read<HomeBloc>();
    unawaited(getIt<Haptics>().tick());
    final Option<FixOutcome> outcome =
        await holdingHome(home, () => FixSheet.show(context, _fixBloc(getIt, successOnSave: false)..add(const FixLoadRequested())));
    outcome.map((FixOutcome done) => home.add(HomeFixDone(done)));
  }

  /// Opens *Fix my number* over Settings from the last row of *Money*. No hero is under the sheet, so
  /// `success` fires as it exits and the Undo shows on Settings through its [FixUndoBloc] (FR-FX-5 AC-5).
  static Future<void> openFixFromSettings(BuildContext context, GetIt getIt) async {
    final FixUndoBloc undo = context.read<FixUndoBloc>();
    unawaited(getIt<Haptics>().tick());
    final Option<FixOutcome> outcome =
        await FixSheet.show(context, _fixBloc(getIt, successOnSave: true)..add(const FixLoadRequested()));
    outcome.map((FixOutcome done) => undo.add(FixUndoOffered(done)));
  }

  static FixBloc _fixBloc(GetIt getIt, {required bool successOnSave}) => FixBloc(
        getCycleSummary: getIt<GetCycleSummary>(),
        fix: getIt<FixMyNumberUseCase>(),
        ledger: getIt<LedgerRepository>(),
        clock: getIt<Clock>(),
        haptics: getIt<Haptics>(),
        successOnSave: successOnSave,
      );

  /// Opens the amount sheet of a bill waiting on Home over [context] (D123). The write reloads
  /// Home through the change streams; the outcome goes through Home so its Undo shows there.
  static Future<void> enterBill(BuildContext context, GetIt getIt, Occurrence occurrence) async {
    final HomeBloc home = context.read<HomeBloc>();
    final Option<BillAmountOutcome> outcome = await holdingHome(home, () => BillAmountSheet.show(
      context,
      BillAmountBloc(
        occurrence: occurrence,
        getLastAmount: getIt<GetLastBillAmount>(),
        enter: getIt<EnterBillAmount>(),
        skip: getIt<SkipBillOccurrence>(),
        haptics: getIt<Haptics>(),
        clock: getIt<Clock>(),
      )..add(const BillAmountLoadRequested()),
    ));
    outcome.map((BillAmountOutcome done) => home.add(HomeBillAmountDone(done)));
  }

  static void _openReminded(BuildContext context, GetIt getIt, RemindersState state) {
    if (state is! RemindersBillOpened) {
      return;
    }
    Navigator.of(context).popUntil((Route<void> route) => route.isFirst);
    state.bill.map((Occurrence occurrence) => enterBill(context, getIt, occurrence));
  }

  /// Asks "Remind you on the day it's due?" once a changing or card bill exists and it was
  /// never answered (spec §5, D126).
  static Future<void> offerReminders(BuildContext context, GetIt getIt) async {
    final bool ask = (await getIt<ShouldAskBillReminders>()(const NoParams()).run()).getOrElse((Failure _) => false);
    if (!ask || !context.mounted) {
      return;
    }
    final Option<bool> answer = await RemindAskSheet.show(context);
    if (answer case Some(:final bool value)) {
      final bool on = (await getIt<AnswerBillReminders>()(value).run()).getOrElse((Failure _) => true);
      // why: a refused permission is otherwise silent, and the ask never comes back (E-i).
      if (value && !on && context.mounted) {
        await RemindAskSheet.showRefused(context);
      }
    }
  }

  /// Every entry of [cycle], filtered to [categoryId] when set (FR-SP-6).
  static Widget entries(
    GetIt getIt, {
    required PayCycle cycle,
    required Option<int> categoryId,
    required ValueChanged<Entry> onEdit,
  }) =>
      BlocProvider<EntriesBloc>(
        create: (BuildContext _) => EntriesBloc(
          cycle: cycle,
          filter: categoryId,
          ledger: getIt<LedgerRepository>(),
          categories: getIt<CategoryRepository>(),
          deleteEntry: getIt<DeleteEntry>(),
          restoreEntry: getIt<RestoreEntry>(),
          haptics: getIt<Haptics>(),
        )..add(const EntriesLoadRequested()),
        child: EntriesPage(cycle: cycle, today: getIt<Clock>().today(), onEdit: onEdit),
      );

  /// The month story of the cycle [cyclesBack] cycles before the current one (FR-SP-7).
  static Widget monthStory(GetIt getIt, {required int cyclesBack}) => BlocProvider<MonthStoryBloc>(
        create: (BuildContext _) =>
            MonthStoryBloc(getStory: getIt<GetMonthStory>(), cyclesBack: cyclesBack)..add(const MonthStoryLoadRequested()),
        child: Builder(
          builder: (BuildContext context) => MonthStoryPage(
            today: getIt<Clock>().today(),
            onAskAi: (PayCycle cycle) => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (BuildContext _) => askAi(getIt, cycle: cycle)),
            ),
          ),
        ),
      );

  /// Ask AI for [cycle], the one Spends shows (FR-AI).
  static Widget askAi(GetIt getIt, {required PayCycle cycle}) => Builder(
        // why: the category names are read here, not in `create`, which may not listen to
        // inherited widgets such as the localisations.
        builder: (BuildContext context) {
          final AppLocalizations strings = AppLocalizations.of(context);
          return BlocProvider<AskAiBloc>(
            create: (BuildContext _) => AskAiBloc(
              cycle: cycle,
              getInput: getIt<GetPromptInput>(),
              handoff: getIt<AiHandoff>(),
              haptics: getIt<Haptics>(),
              nameOf: (Category category) => category.labelIn(strings),
            )..add(const AskAiLoadRequested()),
            child: const AskAiPage(),
          );
        },
      );

  /// Settings, one level deep (FR-SE); [onDataReplaced] reloads the app after a restore, an undo or
  /// *Delete everything* (D139). [onNudgeChanged] re-arms the nudges after the *Daily nudge* switch is flipped.
  /// [comingBack] is Home's, shared with the *Paid for others* row and the page it opens (FR-PO-5).
  static Widget settings(
    GetIt getIt, {
    required ComingBackBloc comingBack,
    required VoidCallback onDataReplaced,
    required VoidCallback onNudgeChanged,
  }) => MultiBlocProvider(
        providers: <BlocProvider<Object?>>[
          BlocProvider<ComingBackBloc>.value(value: comingBack),
          BlocProvider<IncomeBloc>(
            create: (BuildContext _) => IncomeBloc(
              getIncome: getIt<GetIncome>(),
              recurring: getIt<RecurringRepository>(),
              ledger: getIt<LedgerRepository>(),
            )..add(const IncomeLoadRequested()),
          ),
          // why: Home's snackbar host is under the Settings route, so a fix made here keeps its Undo in the
          // Settings route (D179, C12).
          BlocProvider<FixUndoBloc>(
            create: (BuildContext _) => FixUndoBloc(deleteEntry: getIt<DeleteEntry>(), haptics: getIt<Haptics>()),
          ),
        ],
        child: Builder(
          builder: (BuildContext context) => SettingsPage(
            incomeBloc: context.read<IncomeBloc>(),
            onFixMyNumber: () => openFixFromSettings(context, getIt),
            wrapContent: (Widget content) => FixUndoListener(child: content),
            paidForOthers: PaidForOthersSettingsRow(onOpen: () => openComingBack(context, getIt)),
            onOpenIncome: (Income income) => IncomeSheet.show(
              context,
              IncomeSheetBloc(
                income: income,
                changeAmount: getIt<ChangeIncomeAmount>(),
                correctPay: getIt<CorrectLatestPay>(),
                changeRule: getIt<ChangePayRule>(),
                summary: getIt<GetCycleSummary>(),
                newRuleLabel: AppLocalizations.of(context).categoryName(CategoryKeys.salary),
                haptics: getIt<Haptics>(),
              ),
            ),
            onOpenBills: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (BuildContext _) => bills(getIt)),
            ),
            onOpenSavings: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (BuildContext _) => bills(getIt, kind: EntryKind.saved)),
            ),
            themeBloc: context.read<ThemeBloc>(),
            onOpenCategories: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (BuildContext _) => categories(getIt)),
            ),
            shortcuts: BlocProvider<ShortcutRowsBloc>(
              create: (BuildContext _) => ShortcutRowsBloc(platform: getIt<ShortcutsPlatform>())..add(const ShortcutRowsLoadRequested()),
              child: const ShortcutsGroup(),
            ),
            nudge: BlocProvider<NudgeRowBloc>(
              create: (BuildContext _) => NudgeRowBloc(
                getSwitch: getIt<GetNudgeSwitch>(),
                answer: getIt<AnswerNudge>(),
                haptics: getIt<Haptics>(),
              )..add(const NudgeRowLoadRequested()),
              child: NudgeRow(onChanged: onNudgeChanged),
            ),
            yourHisaab: _yourHisaab(getIt, onDataReplaced: () {
              onDataReplaced();
              context.read<IncomeBloc>().add(const IncomeLoadRequested());
            }),
          ),
        ),
      );

  /// Settings › Categories (FR-SE-2, D138); a *Spent* category's sheet gets its *Your usual* row
  /// with a bloc of its own (AC-6, D153).
  static Widget categories(GetIt getIt) => BlocProvider<CategoriesBloc>(
        create: (BuildContext _) => CategoriesBloc(
          categories: getIt<CategoryRepository>(),
          addOwnCategory: getIt<AddOwnCategory>(),
          renameCategory: getIt<RenameCategory>(),
          changeCategoryIcon: getIt<ChangeCategoryIcon>(),
          setCategoryHidden: getIt<SetCategoryHidden>(),
        )..add(const CategoriesLoadRequested()),
        child: CategoriesPage(
          usualRow: (Category category) => BlocProvider<UsualRowBloc>(
            key: ValueKey<int>(category.id),
            create: (BuildContext _) => UsualRowBloc(
              categoryId: category.id,
              getIndex: getIt<GetHabitIndex>(),
              forget: getIt<ForgetUsual>(),
              restore: getIt<RestoreUsual>(),
              clock: getIt<Clock>(),
            )..add(const UsualRowLoadRequested()),
            child: Builder(
              builder: (BuildContext context) => YourUsualRow(name: category.labelIn(AppLocalizations.of(context))),
            ),
          ),
        ),
      );

  /// Settings' *Your hisaab* group with its bloc (FR-SE-4, D139).
  static Widget _yourHisaab(GetIt getIt, {required VoidCallback onDataReplaced}) => BlocProvider<YourHisaabBloc>(
        create: (BuildContext _) => YourHisaabBloc(
          backups: getIt<BackupRepository>(),
          clock: getIt<Clock>(),
          haptics: getIt<Haptics>(),
        )..add(const YourHisaabLoadRequested()),
        child: YourHisaabNotices(
          onDataReplaced: onDataReplaced,
          child: Builder(
            builder: (BuildContext context) => YourHisaabGroup(
              today: getIt<Clock>().today(),
              onOpenDelete: () {
                final NavigatorState navigator = Navigator.of(context);
                navigator.push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext _) => deleteEverything(
                      getIt,
                      context.read<YourHisaabBloc>(),
                      onDeleted: () {
                        // why: Settings and this page sit on the old data; the root shows
                        // onboarding once it reloads.
                        navigator.popUntil((Route<void> route) => route.isFirst);
                        onDataReplaced();
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

  /// *Delete everything* (FR-SE-4 AC-4..8), sharing Settings' [yourHisaab] bloc for *Back up first*.
  static Widget deleteEverything(GetIt getIt, YourHisaabBloc yourHisaab, {required VoidCallback onDeleted}) =>
      MultiBlocProvider(
        providers: <BlocProvider<Object?>>[
          BlocProvider<YourHisaabBloc>.value(value: yourHisaab),
          BlocProvider<DeleteEverythingBloc>(
            create: (BuildContext _) => DeleteEverythingBloc(
              deleteEverything: getIt<DeleteEverything>(),
              haptics: getIt<Haptics>(),
            ),
          ),
        ],
        child: DeleteEverythingPage(today: getIt<Clock>().today(), haptics: getIt<Haptics>(), onDeleted: onDeleted),
      );

  /// The Fixed bills list, or Savings for [kind] *Saved* (FR-SE-1, D120): Add opens the editor,
  /// a row opens the sheet.
  static Widget bills(GetIt getIt, {EntryKind kind = EntryKind.spent}) => BlocProvider<BillsBloc>(
        create: (BuildContext _) => BillsBloc(
          getBills: getIt<GetBills>(),
          deleteBill: getIt<DeleteBill>(),
          restoreBill: getIt<RestoreBill>(),
          recurring: getIt<RecurringRepository>(),
          haptics: getIt<Haptics>(),
          getSavedTotal: getIt<GetSavedTotal>(),
          ledger: getIt<LedgerRepository>(),
          getSetAside: getIt<GetSetAside>(),
          deleteEntry: getIt<DeleteEntry>(),
          kind: kind,
        )..add(const BillsLoadRequested()),
        child: Builder(
          builder: (BuildContext context) => BillsPage(
            kind: kind,
            today: Option<CalendarDate>.of(getIt<Clock>().today()),
            onPutInExtra: kind == EntryKind.saved
                ? () => PutInSheet.show(
                      context,
                      PutInExtraBloc(
                        getCycleSummary: getIt<GetCycleSummary>(),
                        putInExtra: getIt<PutInExtra>(),
                        haptics: getIt<Haptics>(),
                      )..add(const PutInExtraLoadRequested()),
                    )
                : null,
            onAdd: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(builder: (BuildContext _) => billEditor(getIt, kind: kind)));
              if (context.mounted) {
                await offerReminders(context, getIt);
              }
            },
            onEdit: (RecurringRule bill) async {
              final BillsBloc bills = context.read<BillsBloc>();
              // why: a change reloads the list through RecurringRepository.changes; only a
              // delete needs the list, which owns its Undo.
              switch (await openBillSheet(context, getIt, bill)) {
                case BillSheetDeleted(:final RecurringRule rule):
                  bills.add(BillsDeleteRequested(rule));
                case BillSheetUsed(:final UsedOutcome outcome):
                  bills.add(BillsUsedDone(outcome));
                case BillSheetBought(:final UsedOutcome outcome):
                  bills.add(BillsBoughtDone(outcome));
                case BillSheetUnchanged() || BillSheetChanged():
              }
            },
          ),
        ),
      );

  /// Adds a bill, or a saving for [kind] *Saved*, one question at a time (FR-SE-1, D120).
  static Widget billEditor(GetIt getIt, {EntryKind kind = EntryKind.spent}) => BlocProvider<BillEditorBloc>(
        create: (BuildContext _) => BillEditorBloc(addBill: getIt<AddBill>(), haptics: getIt<Haptics>(), kind: kind),
        child: const BillEditorPage(),
      );

  /// Opens [rule]'s bill sheet over [context] (FR-SE-1, D118) and reports what it did; the
  /// caller deletes on [BillSheetDeleted], so its own Undo goes with it. A bill that now changes
  /// may be asked about reminders first.
  static Future<BillSheetOutcome> openBillSheet(BuildContext context, GetIt getIt, RecurringRule rule) async {
    final BillSheetOutcome outcome = await BillSheet.show(
      context,
      BillSheetBloc(
        rule: rule,
        editBill: getIt<EditBill>(),
        getStatus: getIt<GetBillStatus>(),
        haptics: getIt<Haptics>(),
        getSetAside: getIt<GetSetAside>(),
        useFromSavings: getIt<UseFromSavings>(),
        deleteBill: getIt<DeleteBill>(),
        deleteEntry: getIt<DeleteEntry>(),
        getTargetDayEffect: getIt<GetTargetDayEffect>(),
        getCardCheck: getIt<GetCardCheck>(),
        clock: getIt<Clock>(),
      ),
      used: rule.kind == EntryKind.saved
          ? UsedBloc(getSetAside: getIt<GetSetAside>(), useFromSavings: getIt<UseFromSavings>(), haptics: getIt<Haptics>())
          : null,
    );
    // why: a bill switched to *Changes every month* or *Credit card* is the first one that waits.
    if (outcome case BillSheetChanged(:final RecurringRule rule) when rule.amountMode != AmountMode.fixed && context.mounted) {
      await offerReminders(context, getIt);
    }
    return outcome;
  }

  /// Opens the Add tray from Home's [context], reusing Home's summary and categories. Home holds
  /// its numbers until the tray has fully closed, so the drain plays in view (FR-AD-5).
  ///
  /// A new *Spent* tray gets *your usual* from the habits already loaded, so the pill is in its
  /// first frame or not there at all (FR-AD-10 AC-1); a one-tap add is handed back to the
  /// [HabitsBloc] above [context] for its Undo (BR-10). Any other new *Spent* save goes to the
  /// [SavedNoticeBloc] for "Saved ₹2,400 to Food" with *Split* and *Undo* (FR-PO-1); the edit
  /// tray's *Some was for others* opens the split sheet once the tray has gone (FR-PO-2).
  /// Completes with true when a pill add's or a new save's Undo is being offered, so a caller can
  /// keep a sheet from covering it.
  static Future<bool> openAddTray(
    BuildContext context,
    GetIt getIt, {
    EntryKind kind = EntryKind.spent,
    Option<Entry> editing = const Option<Entry>.none(),
    Option<UsualSpend> carry = const Option<UsualSpend>.none(),
  }) async {
    final HomeState home = context.read<HomeBloc>().state;
    final List<Category> categories = await _categories(context, getIt);
    if (!context.mounted) {
      return false;
    }
    final HabitsBloc habitsBloc = context.read<HabitsBloc>();
    final HabitsState habits = habitsBloc.state;
    // why: a carried habit (the missed-log line's) replaces the detector, so the pill shows
    // outside its window (FR-AD-10 AC-1).
    final Option<UsualSpend> usual = carry.isSome()
        ? carry
        : habits is HabitsReady && editing.isNone() && kind == EntryKind.spent
            ? UsualSpendDetector.suggest(habits.index, now: getIt<Clock>().now(), categories: categories)
            : const Option<UsualSpend>.none();
    final AddEntryBloc bloc = AddEntryBloc(
      saveEntry: getIt<SaveEntry>(),
      deleteEntry: getIt<DeleteEntry>(),
      addOwnCategory: getIt<AddOwnCategory>(),
      haptics: getIt<Haptics>(),
      clock: getIt<Clock>(),
      categories: categories,
      summary: home is HomeReady ? Option<CycleSummary>.of(home.summary) : const Option<CycleSummary>.none(),
      editing: editing,
      kind: kind,
      usual: usual,
    );
    final SavedNoticeBloc notices = context.read<SavedNoticeBloc>();
    await holdingHome(context.read<HomeBloc>(), () => AddEntryTray.show(context, bloc));
    switch (bloc.state) {
      // why: the pill's own notice gains Split (FR-PO-1), so the saved notice is not shown as well.
      case AddEntryFinished(added: Some<Entry>(value: final Entry entry)):
        usual.map((UsualSpend spend) => habitsBloc.add(HabitsUsualAdded(UsualAdd(entry: entry, category: spend.category))));
        return usual.isSome();
      // why: a save that made its category on the More sheet says so, so Undo hides it again (FR-AD-9 AC-8).
      case AddEntryFinished(saved: Some<Entry>(value: final Entry entry), :final Option<(Category, Entry)> made):
        return (await _categoryFor(getIt, categories, entry))
            .map((Category category) => notices.add(SavedNoticeOffered(entry: entry, category: category, made: made.isSome())))
            .isSome();
      case AddEntryFinished(split: Some<Entry>(value: final Entry entry)) when context.mounted:
        await openSplit(context, getIt, entry);
      default:
        break;
    }
    return false;
  }

  /// Opens the split sheet for [shown] over Home, from the saved notice or the edit tray's *Some
  /// was for others* row (FR-PO-1, FR-PO-2). Home holds its numbers until the sheet has gone, so
  /// the hero rolls in view. Completes once the sheet has closed.
  ///
  /// The sheet starts from the entry as stored now, not as [shown] when the notice appeared: it may
  /// have been edited or deleted since. A deleted one opens nothing.
  static Future<void> openSplit(BuildContext context, GetIt getIt, Entry shown) async {
    final HomeBloc home = context.read<HomeBloc>();
    final Option<Entry> stored = (await getIt<LedgerRepository>().byId(shown.id).run()).toOption();
    if (!context.mounted) {
      return;
    }
    final Entry? entry = stored.toNullable();
    if (entry == null) {
      return;
    }
    final Option<Category> category = await _categoryFor(getIt, await _categories(context, getIt), entry);
    if (!context.mounted) {
      return;
    }
    final AppLocalizations strings = AppLocalizations.of(context);
    final SplitBloc bloc = SplitBloc(
      entry: entry,
      shares: getIt<SharesRepository>(),
      splitEntry: getIt<SplitEntry>(),
      haptics: getIt<Haptics>(),
    );
    final String name = category.match(() => strings.categoryName('other'), (Category c) => c.labelIn(strings));
    await holdingHome(home, () => SplitSheet.show(context, bloc, category: name));
  }

  /// Pushes *Coming back* with the [ComingBackBloc] above [context] (FR-PO-5), from Home's line or
  /// the Settings row.
  static Future<void> openComingBack(BuildContext context, GetIt getIt) async {
    final ComingBackBloc bloc = context.read<ComingBackBloc>();
    final List<Category> categories = (await getIt<CategoryRepository>().all().run()).getOrElse((Failure _) => const <Category>[]);
    if (!context.mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => BlocProvider<ComingBackBloc>.value(
          value: bloc,
          child: ComingBackPage(
            categories: <int, Category>{for (final Category category in categories) category.id: category},
            haptics: getIt<Haptics>(),
          ),
        ),
      ),
    );
  }

  /// Home's categories when it has loaded, else the stored ones; none when they can't be read.
  static Future<List<Category>> _categories(BuildContext context, GetIt getIt) async {
    final HomeState home = context.read<HomeBloc>().state;
    return home is HomeReady
        ? home.categories.values.toList()
        : (await getIt<CategoryRepository>().all().run()).getOrElse((Failure _) => const <Category>[]);
  }

  /// [entry]'s category from [known], else from the stored ones: one made in the tray (*Save in
  /// {name}*, D138) is in neither Home's list nor one read before the tray opened. None when it
  /// can't be found or read.
  static Future<Option<Category>> _categoryFor(GetIt getIt, List<Category> known, Entry entry) async {
    final Option<Category> found = _categoryOf(known, entry);
    if (found.isSome()) {
      return found;
    }
    final List<Category> stored = (await getIt<CategoryRepository>().all().run()).getOrElse((Failure _) => const <Category>[]);
    return _categoryOf(stored, entry);
  }

  static Option<Category> _categoryOf(List<Category> categories, Entry entry) =>
      Option<Category>.fromNullable(categories.where((Category c) => c.id == entry.categoryId).firstOrNull);
}
