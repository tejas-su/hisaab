import 'package:hisaab/ask_ai/ask_ai.dart';
import 'package:hisaab/backup/backup.dart';
import 'package:hisaab/core/design/haptics.dart';
import 'package:hisaab/core/money/money_formatter.dart';
import 'package:hisaab/core/notifications/bill_reminders.dart';
import 'package:hisaab/core/notifications/nudges.dart';
import 'package:hisaab/core/update/app_updater.dart';
import 'package:hisaab/core/time/clock.dart';
import 'package:hisaab/core/time/period_calculator.dart';
import 'package:hisaab/habits/habits.dart';
import 'package:hisaab/home/home.dart';
import 'package:hisaab/ledger/ledger.dart';
import 'package:hisaab/spends/spends.dart';
import 'package:hisaab/onboarding/onboarding.dart';
import 'package:hisaab/onboarding/data/repository/onboarding_draft_repository_impl.dart';
import 'package:hisaab/settings/settings.dart';
import 'package:hisaab/shortcuts/shortcuts.dart';
import 'package:get_it/get_it.dart';

import 'fakes/fake_backup_repository.dart';
import 'fakes/fake_ai_handoff.dart';
import 'fakes/fake_app_preferences_repository.dart';
import 'fakes/fake_bill_reminders.dart';
import 'fakes/fake_budget_settings_repository.dart';
import 'fakes/fake_category_repository.dart';
import 'fakes/fake_clock.dart';
import 'fakes/fake_haptics.dart';
import 'fakes/fake_nudge_state_repository.dart';
import 'fakes/fake_nudges.dart';
import 'fakes/fake_app_updater.dart';
import 'fakes/fake_ledger_repository.dart';
import 'fakes/fake_recurring_repository.dart';
import 'fakes/fake_shares_repository.dart';
import 'fakes/fake_shortcuts_platform.dart';
import 'fakes/fake_suggestion_state_repository.dart';
import 'fixtures/ask_ai/prompt_input.dart';
import 'fixtures/ledger/worked_example.dart';

/// In-memory stand-ins for every service, seeded with the SPEC worked example by default.
final class FakeServices {
  FakeServices({bool onboardingDone = true, List<Entry>? entries, List<RecurringRule>? rules})
      : preferences = FakeAppPreferencesRepository(done: onboardingDone),
        ledger = FakeLedgerRepository(entries ?? WorkedExample.entries),
        recurring = FakeRecurringRepository(rules ?? WorkedExample.rules);

  final FakeAppPreferencesRepository preferences;
  final FakeLedgerRepository ledger;
  final FakeRecurringRepository recurring;

  /// People, shares and paybacks; its writes reach [ledger].
  late final FakeSharesRepository shares = FakeSharesRepository(ledger: ledger);
  final FakeCategoryRepository categories = FakeCategoryRepository();
  final FakeBudgetSettingsRepository settings = FakeBudgetSettingsRepository();
  final FakeHaptics haptics = FakeHaptics();
  final FakeAiHandoff handoff = FakeAiHandoff();
  final FakeBillReminders reminders = FakeBillReminders();

  /// The daily nudges and what they remember.
  final FakeNudges nudges = FakeNudges();

  /// Play's in-app updates (D248); none waits unless a test says so.
  final FakeAppUpdater updater = FakeAppUpdater();
  final FakeNudgeStateRepository nudgeStates = FakeNudgeStateRepository();
  final FakeClock clock = FakeClock(WorkedExample.now);
  final FakeBackupRepository backups = FakeBackupRepository();

  /// The widget, tile and shortcut's platform.
  final FakeShortcutsPlatform shortcuts = FakeShortcutsPlatform();

  /// The widget's projection over these fakes.
  ProjectWidgetDays get projectWidgetDays => ProjectWidgetDays(
        ledger: ledger,
        recurring: recurring,
        settings: settings,
        periods: const PeriodCalculator(),
        clock: clock,
      );

  /// The *your usual* quiet states; only the habits code reads it.
  final FakeSuggestionStateRepository states = FakeSuggestionStateRepository();

  GetCycleSummary get getCycleSummary => GetCycleSummary(
        ledger: ledger,
        recurring: recurring,
        settings: settings,
        periods: const PeriodCalculator(),
        clock: clock,
      );

  /// Arms the reminders over these fakes.
  ArmBillReminders get armBillReminders =>
      ArmBillReminders(recurring: recurring, summary: getCycleSummary, reminders: reminders, clock: clock);

  PostDueRecurring get postDue => PostDueRecurring(recurring: recurring, ledger: ledger, clock: clock);

  /// A [HomeBloc] over these fakes; the caller loads and closes it. With [getSetAside] it also
  /// works out the reached line's candidate (BR-23).
  HomeBloc homeBloc({GetSetAside? getSetAside}) => HomeBloc(
        getCycleSummary: getCycleSummary,
        postDueRecurring: postDue,
        getDueSoonBill: GetDueSoonBill(recurring: recurring, ledger: ledger, clock: clock),
        ledger: ledger,
        recurring: recurring,
        categories: categories,
        deleteEntry: DeleteEntry(ledger: ledger),
        restoreEntry: RestoreEntry(ledger: ledger),
        deleteBill: DeleteBill(recurring: recurring),
        restoreBill: RestoreBill(recurring: recurring),
        undoBillAmount: UndoBillAmount(ledger: ledger, recurring: recurring),
        unskipBill: UnskipBillOccurrence(recurring: recurring),
        haptics: haptics,
        settings: settings,
        getSetAside: getSetAside,
      );

  /// The limit offer's use case over these fakes.
  GetSuggestedLimits get getSuggestedLimits => GetSuggestedLimits(
        ledger: ledger,
        recurring: recurring,
        settings: settings,
        categories: categories,
        periods: const PeriodCalculator(),
        clock: clock,
      );

  /// The Spends overview over these fakes.
  GetSpendsOverview get getSpendsOverview => GetSpendsOverview(
        ledger: ledger,
        recurring: recurring,
        settings: settings,
        categories: categories,
        suggestLimits: getSuggestedLimits,
        periods: const PeriodCalculator(),
        clock: clock,
      );

  /// A [SpendsBloc] over these fakes; the caller loads and closes it.
  /// An [AskAiBloc] for the worked example's cycle over these fakes; the caller loads and closes it.
  AskAiBloc askAiBloc() => AskAiBloc(
        cycle: workedCycles.first,
        getInput: GetPromptInput(
          ledger: ledger,
          recurring: recurring,
          settings: settings,
          categories: categories,
          periods: const PeriodCalculator(),
          clock: clock,
        ),
        handoff: handoff,
        haptics: haptics,
        nameOf: englishName,
      );

  SpendsBloc spendsBloc() => SpendsBloc(
        getOverview: getSpendsOverview,
        applyLimits: ApplySuggestedLimits(categories: categories),
        isIncomeSetUp: isIncomeSetUp,
        ledger: ledger,
        haptics: haptics,
      );

  /// Whether income is set up, over these fakes (FR-SP-9 AC-1).
  IsIncomeSetUp get isIncomeSetUp => IsIncomeSetUp(getIncome: GetIncome(recurring: recurring, ledger: ledger, clock: clock), ledger: ledger);

  /// Registers every service the app's routes look up, backed by these fakes.
  GetIt register(GetIt getIt) => getIt
    ..registerSingleton<Clock>(clock)
    ..registerSingleton<Haptics>(haptics)
    ..registerSingleton<PeriodCalculator>(const PeriodCalculator())
    ..registerSingleton<MoneyFormatter>(MoneyFormatter())
    ..registerSingleton<AppPreferencesRepository>(preferences)
    ..registerSingleton<BillReminders>(reminders)
    ..registerSingleton<LedgerRepository>(ledger)
    ..registerSingleton<RecurringRepository>(recurring)
    ..registerSingleton<CategoryRepository>(categories)
    ..registerSingleton<BudgetSettingsRepository>(settings)
    ..registerSingleton<SharesRepository>(shares)
    ..registerSingleton<PinCarryStart>(PinCarryStart(ledger: ledger, settings: settings))
    ..registerSingleton<SaveEntry>(SaveEntry(ledger: ledger, recurring: recurring, shares: shares, clock: clock))
    ..registerSingleton<SplitEntry>(SplitEntry(ledger: ledger, shares: shares))
    ..registerSingleton<GetComingBack>(GetComingBack(shares: shares))
    ..registerSingleton<GiveBack>(GiveBack(shares: shares, clock: clock))
    ..registerSingleton<UndoGiveBack>(UndoGiveBack(shares: shares))
    ..registerSingleton<WriteOff>(WriteOff(shares: shares))
    ..registerSingleton<UndoWriteOff>(UndoWriteOff(ledger: ledger, shares: shares))
    ..registerSingleton<RenamePerson>(RenamePerson(shares: shares))
    ..registerSingleton<DeleteEntry>(DeleteEntry(ledger: ledger))
    ..registerSingleton<RestoreEntry>(RestoreEntry(ledger: ledger))
    ..registerSingleton<PostDueRecurring>(postDue)
    ..registerSingleton<GetDueSoonBill>(GetDueSoonBill(recurring: recurring, ledger: ledger, clock: clock))
    ..registerSingleton<GetCardCheck>(GetCardCheck(ledger: ledger, clock: clock))
    ..registerSingleton<GetLastBillAmount>(GetLastBillAmount(ledger: ledger, clock: clock))
    ..registerSingleton<GetBillStatus>(GetBillStatus(ledger: ledger, clock: clock, summary: getCycleSummary))
    ..registerSingleton<GetBills>(GetBills(recurring: recurring))
    ..registerSingleton<AddBill>(AddBill(recurring: recurring, categories: categories, clock: clock))
    ..registerSingleton<EditBill>(EditBill(recurring: recurring, categories: categories, clock: clock))
    ..registerSingleton<EnterBillAmount>(EnterBillAmount(ledger: ledger, recurring: recurring))
    ..registerSingleton<UndoBillAmount>(UndoBillAmount(ledger: ledger, recurring: recurring))
    ..registerSingleton<SkipBillOccurrence>(SkipBillOccurrence(recurring: recurring))
    ..registerSingleton<UnskipBillOccurrence>(UnskipBillOccurrence(recurring: recurring))
    ..registerSingleton<DeleteBill>(DeleteBill(recurring: recurring))
    ..registerSingleton<RestoreBill>(RestoreBill(recurring: recurring))
    ..registerSingleton<GetCycleSummary>(getCycleSummary)
    ..registerSingleton<FixMyNumberUseCase>(
      FixMyNumberUseCase(summary: getCycleSummary, ledger: ledger, categories: categories, settings: settings, clock: clock),
    )
    ..registerSingleton<ArmBillReminders>(armBillReminders)
    ..registerSingleton<ShouldAskBillReminders>(ShouldAskBillReminders(preferences: preferences, recurring: recurring))
    ..registerSingleton<AnswerBillReminders>(AnswerBillReminders(preferences: preferences, reminders: reminders, arm: armBillReminders))
    ..registerSingleton<ShouldAskNudge>(ShouldAskNudge(preferences: preferences))
    ..registerSingleton<AnswerNudge>(AnswerNudge(preferences: preferences, nudges: nudges))
    ..registerSingleton<GetNudgeSwitch>(GetNudgeSwitch(preferences: preferences, nudges: nudges))
    ..registerSingleton<GetSavedTotal>(GetSavedTotal(ledger: ledger))
    ..registerSingleton<GetSetAside>(GetSetAside(recurring: recurring, ledger: ledger))
    ..registerSingleton<GetTargetDayEffect>(GetTargetDayEffect(summary: getCycleSummary, ledger: ledger))
    ..registerSingleton<UseFromSavings>(UseFromSavings(ledger: ledger, categories: categories, clock: clock))
    ..registerSingleton<GetIncome>(GetIncome(recurring: recurring, ledger: ledger, clock: clock))
    ..registerSingleton<ChangeIncomeAmount>(ChangeIncomeAmount(recurring: recurring))
    ..registerSingleton<CorrectLatestPay>(CorrectLatestPay(ledger: ledger))
    ..registerSingleton<ChangePayRule>(ChangePayRule(recurring: recurring, settings: settings, categories: categories, clock: clock))
    ..registerSingleton<PutInExtra>(
      PutInExtra(getCycleSummary: getCycleSummary, ledger: ledger, categories: categories, clock: clock),
    )
    ..registerSingleton<GetSuggestedLimits>(getSuggestedLimits)
    ..registerSingleton<ApplySuggestedLimits>(ApplySuggestedLimits(categories: categories))
    ..registerSingleton<AddOwnCategory>(AddOwnCategory(categories: categories))
    ..registerSingleton<RenameCategory>(RenameCategory(categories: categories))
    ..registerSingleton<ChangeCategoryIcon>(ChangeCategoryIcon(categories: categories))
    ..registerSingleton<SetCategoryHidden>(SetCategoryHidden(categories: categories))
    ..registerSingleton<GetSpendsOverview>(getSpendsOverview)
    ..registerSingleton<GetPromptInput>(
      GetPromptInput(
        ledger: ledger,
        recurring: recurring,
        settings: settings,
        categories: categories,
        periods: const PeriodCalculator(),
        clock: clock,
      ),
    )
    ..registerSingleton<AiHandoff>(handoff)
    ..registerSingleton<BackupRepository>(backups)
    ..registerSingleton<ShortcutsPlatform>(shortcuts)
    ..registerSingleton<Nudges>(nudges)
    ..registerSingleton<AppUpdater>(updater)
    ..registerSingleton<ProjectWidgetDays>(projectWidgetDays)
    ..registerSingleton<SuggestionStateRepository>(states)
    ..registerSingleton<GetHabitIndex>(GetHabitIndex(ledger: ledger, categories: categories, states: states, clock: clock))
    ..registerSingleton<ArmNudges>(
      ArmNudges(
        getHabitIndex: GetHabitIndex(ledger: ledger, categories: categories, states: states, clock: clock),
        nudgeStates: nudgeStates,
        ledger: ledger,
        categories: categories,
        nudges: nudges,
        clock: clock,
        categoryLabel: (Category category) => category.key,
      ),
    )
    ..registerSingleton<UndoUsualAdd>(UndoUsualAdd(states: states, ledger: ledger, clock: clock))
    ..registerSingleton<MarkMissedLogAsked>(MarkMissedLogAsked(states: states, clock: clock))
    ..registerSingleton<ForgetUsual>(ForgetUsual(states: states, clock: clock))
    ..registerSingleton<RestoreUsual>(RestoreUsual(states: states))
    ..registerSingleton<DeleteEverything>(DeleteEverything(backups: backups, reminders: reminders, nudges: nudges))
    ..registerSingleton<IsIncomeSetUp>(isIncomeSetUp)
    ..registerSingleton<GetAffordInputs>(
      GetAffordInputs(ledger: ledger, recurring: recurring, settings: settings, summary: getCycleSummary, periods: const PeriodCalculator(), clock: clock),
    )
    ..registerSingleton<StartSavingFor>(
      StartSavingFor(
        addBill: AddBill(recurring: recurring, categories: categories, clock: clock),
        editBill: EditBill(recurring: recurring, categories: categories, clock: clock),
        recurring: recurring,
      ),
    )
    ..registerSingleton<UndoStartSaving>(UndoStartSaving(recurring: recurring))
    ..registerSingleton<OnboardingDraftRepository>(OnboardingDraftRepositoryImpl(preferences: preferences))
    ..registerSingleton<CompleteOnboarding>(
      CompleteOnboarding(
        categories: categories,
        recurring: recurring,
        preferences: preferences,
        postDue: postDue,
        clock: clock,
      ),
    );

  /// Closes the fakes' change streams.
  Future<void> dispose() async {
    await ledger.dispose();
    await recurring.dispose();
    await reminders.dispose();
    await nudges.dispose();
    await shortcuts.dispose();
  }
}
