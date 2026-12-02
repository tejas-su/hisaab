/// Table names; the only place they are spelled out.
abstract final class Tables {
  static const String categories = 'categories';
  static const String recurring = 'recurring';
  static const String transactions = 'transactions';
  static const String settings = 'settings';

  /// Months a changing bill didn't go out (schema v3, D120; used from Phase 2).
  static const String recurringSkips = 'recurring_skips';

  /// The quiet, rest and forget state of each category's *your usual* (schema v4, D153).
  static const String suggestionState = 'suggestion_state';

  /// The daily nudge's armed time, ignored streak and rest, per category or for the general nudge (schema v6, BR-22.12).
  static const String nudgeState = 'nudge_state';

  /// Named people an expense can be split with (schema v8, BR-25, D231).
  static const String people = 'people';

  /// What each person owes for one entry (schema v8, BR-25).
  static const String entryShares = 'entry_shares';

  /// Money a person paid back; never income (schema v8, BR-25, D228).
  static const String paybacks = 'paybacks';
}

/// Columns of [Tables.categories].
abstract final class CategoryColumns {
  static const String id = 'id';

  /// Stable seed key; also the l10n key for the default name.
  static const String key = 'key';

  /// User rename; null shows the localised default name.
  static const String customName = 'custom_name';
  static const String iconKey = 'icon_key';
  static const String kind = 'kind';

  /// Optional monthly limit in minor units (SPEC BR-12).
  static const String budgetMinor = 'budget_minor';
  static const String sort = 'sort';
  static const String archived = 'archived';
}

/// Columns of [Tables.recurring].
abstract final class RecurringColumns {
  static const String id = 'id';
  static const String label = 'label';
  static const String amountMinor = 'amount_minor';
  static const String currency = 'currency';
  static const String kind = 'kind';
  static const String categoryId = 'category_id';
  static const String frequency = 'freq';

  /// First occurrence, `YYYY-MM-DD`; its day of month or weekday anchors the schedule.
  static const String anchorDate = 'anchor_date';

  /// 1 when a monthly rule falls on the last day of every month.
  static const String lastDayOfMonth = 'last_day_of_month';
  static const String nextDue = 'next_due';
  static const String active = 'active';

  /// 1 for the salary rule that defines pay cycles (DECISIONS D20); at most one is active.
  static const String isIncomeSource = 'is_income_source';

  /// The bill icon the user picked (`BillIcon` value); null follows the name (D118, schema v2).
  static const String icon = 'icon';

  /// How the amount behaves ([AmountModeValues]); `fixed` for every rule before schema v3 (D120).
  static const String amountMode = 'amount_mode';

  /// The amount a saving aims for, in paise; null means no target. Positive when set (BR-23, schema v7).
  static const String targetMinor = 'target_minor';

  /// The target amount the saving last reached, so a reached target is celebrated once (BR-23, schema v7).
  static const String targetReachedFor = 'target_reached_for';

  /// The day the target was reached, `YYYY-MM-DD` (BR-23, schema v7).
  static const String targetReachedOn = 'target_reached_on';

  /// A card bill's limit in paise; null when not set, above 0 when set (BR-27, schema v10).
  static const String cardLimitMinor = 'card_limit_minor';

  /// A card bill's interest a month in hundredths of a percent (375 is 3.75%); null when not set, 1 to 999 when set
  /// (BR-27, schema v10).
  static const String cardInterestBp = 'card_interest_bp';
}

/// Columns of [Tables.recurringSkips].
abstract final class RecurringSkipColumns {
  static const String recurringId = 'recurring_id';
  static const String date = 'date';
}

/// Columns of [Tables.suggestionState] (SPEC BR-17).
abstract final class SuggestionStateColumns {
  /// The category the row belongs to; also the primary key.
  static const String categoryId = 'category_id';

  /// The day of the last Undo after a pill add, `YYYY-MM-DD`; null when none.
  static const String quietOn = 'quiet_on';

  /// The last day of a rest, `YYYY-MM-DD`; null when it never rested.
  static const String restUntil = 'rest_until';

  /// When *Forget* was tapped, a local ISO instant comparable with entries' `created_at`.
  static const String forgottenAt = 'forgotten_at';

  /// The day *your usual* was last asked about, `YYYY-MM-DD`; null when never (schema v5, BR-17).
  static const String askedOn = 'asked_on';
}

/// Columns of [Tables.nudgeState] (SPEC BR-22.12).
abstract final class NudgeStateColumns {
  /// The category the row belongs to; 0 is the general nudge, so there is no foreign key. Also the primary key.
  static const String categoryId = 'category_id';

  /// When the nudge was last armed, a local ISO instant like `transactions.created_at`; null when never.
  static const String armedFor = 'armed_for';

  /// Nudges settled *ignored* in a row.
  static const String ignoredStreak = 'ignored_streak';

  /// The last day of the nudge's rest, `YYYY-MM-DD`; null when not resting.
  static const String restUntil = 'rest_until';
}

/// Columns of [Tables.people] (SPEC BR-25).
abstract final class PeopleColumns {
  static const String id = 'id';

  /// Trimmed, 1 to 20 characters, unique ignoring case.
  static const String name = 'name';

  /// A local ISO instant like `transactions.created_at`; chips are ordered by it, newest first.
  static const String lastUsedAt = 'last_used_at';
}

/// Columns of [Tables.entryShares] (SPEC BR-25). The primary key is ([entryId], [personId]).
abstract final class EntryShareColumns {
  static const String entryId = 'entry_id';
  static const String personId = 'person_id';

  /// What this person owes for the entry, always above 0.
  static const String amountMinor = 'amount_minor';
}

/// Columns of [Tables.paybacks] (SPEC BR-25).
abstract final class PaybackColumns {
  static const String id = 'id';
  static const String personId = 'person_id';

  /// Always above 0.
  static const String amountMinor = 'amount_minor';

  /// The day it was got back, `YYYY-MM-DD`.
  static const String date = 'date';
  static const String createdAt = 'created_at';
}

/// Stored values of [RecurringColumns.amountMode].
abstract final class AmountModeValues {
  static const String fixed = 'fixed';
  static const String varies = 'varies';
  static const String card = 'card';
}

/// Columns of [Tables.transactions] (an "entry" in the UI; never called a transaction there).
abstract final class TransactionColumns {
  static const String id = 'id';
  static const String amountMinor = 'amount_minor';
  static const String currency = 'currency';
  static const String kind = 'kind';
  static const String categoryId = 'category_id';
  static const String date = 'date';
  static const String note = 'note';
  static const String recurringId = 'recurring_id';
  static const String createdAt = 'created_at';

  /// The saving (a `recurring` row) a *Used* entry was paid from; null on every other kind (schema v5, D175).
  /// Kept apart from [recurringId] because `(recurring_id, date)` is unique (BR-9).
  static const String savingId = 'saving_id';

  /// 1 when a card bill was paid in full, 0 when in part; null on every other entry and on card bills paid
  /// before schema v10. Set together with [cardOnTime] (BR-27).
  static const String cardPaidFull = 'card_paid_full';

  /// 1 when a card bill was paid by its due day, 0 when after; null like [cardPaidFull] (BR-27).
  static const String cardOnTime = 'card_on_time';

  /// Not a column: the alias of the category's `key`, joined in when entries are read (BR-18).
  static const String categoryKey = 'category_key';
}

/// Columns of [Tables.settings].
abstract final class SettingsColumns {
  static const String key = 'key';
  static const String value = 'value';
}

/// Keys stored in [Tables.settings], grouped by owner (DECISIONS D20).
abstract final class SettingKeys {
  /// Ledger-owned.
  static const String currency = 'currency';
  static const String monthStart = 'month_start';
  /// JSON list of earlier pay rules and when they changed (D140).
  static const String paySwitches = 'pay_switches';
  /// The first day whose leftover is carried into the pool, `YYYY-MM-DD`; set once by Home (BR-26, D238).
  static const String carryStart = 'carry_start';
  /// Removed by migration 003 (D120); only that migration reads it.
  static const String keepAsideMinor = 'keep_aside_minor';

  /// Settings-feature-owned.
  static const String themeMode = 'theme_mode';
  static const String onboardingDone = 'onboarding_done';
  static const String onboardingDraft = 'onboarding_draft';

  /// Whether the user wants bill reminders: '1' yes, '0' no, unset when never asked (D126).
  static const String billReminders = 'bill_reminders';

  /// Whether the user wants the daily nudge: '1' yes, '0' no, unset when never asked (BR-22.8).
  static const String nudges = 'nudges';

  /// Backup-feature-owned, and local to this phone: never written into a backup file (D139).
  /// The day of the last backup made here, `YYYY-MM-DD`.
  static const String lastBackup = 'last_backup';

  /// The backup JSON of the data a restore replaced, kept for *Undo restore* (SPEC BR-16).
  static const String restoreSnapshot = 'restore_snapshot';

  /// When that restore ran, an ISO instant comparable with entries' `created_at`.
  static const String restoredAt = 'restored_at';

  /// App-shell-owned, and local to this phone: the Play build the user said *No thanks* to, so
  /// Play's update dialog shows once per build (D248).
  static const String updateDeclined = 'update_declined';

  /// Core-owned, and local to this phone: '1' when the database couldn't be read and was set aside for a fresh one,
  /// so onboarding can offer a restore (D249). A restore or *Delete everything* clears it.
  static const String startedFresh = 'started_fresh';

  /// Whether the one-time install line was shown: '1' once seen. Carried by a backup (schema v5).
  static const String installLineSeen = 'install_line_seen';
}

/// Stored values of the `kind` column.
abstract final class EntryKindValues {
  static const String spent = 'out';
  static const String got = 'in';

  /// Money put into a saving (schema v3, D120).
  static const String saved = 'save';

  /// A credit card bill paid; recorded, never counted (schema v3, used from Phase 2).
  static const String cardPaid = 'card';

  /// Money used from a saving; moves no number (schema v5, BR-19).
  static const String used = 'used';
}

/// Stored values of [RecurringColumns.frequency].
abstract final class FrequencyValues {
  static const String weekly = 'weekly';
  static const String biweekly = 'biweekly';
  static const String monthly = 'monthly';
  static const String yearly = 'yearly';
}

/// Stored values of [SettingKeys.monthStart].
abstract final class MonthStartValues {
  static const String payday = 'payday';
  static const String firstOfMonth = 'first_of_month';
}
