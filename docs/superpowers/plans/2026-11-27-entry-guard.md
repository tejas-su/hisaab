# Entry Guard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** After a new *Spent* save, the saved notice adds one line when the amount is at least 10× the category's typical spend ("Usually about ₹20") or repeats an entry from the last 120 s ("Same as one a moment ago").

**Architecture:** A pure `EntryGuard` in `lib/add_entry/domain/` decides the note from the new entry and the category's recent typed *Spent* entries. Those come from one new ledger read, ordered by `created_at`. A `CheckEntry` use case wraps the read and the guard. `AddEntryBloc` runs it after a new *Spent* save and puts the result on `AddEntryFinished.note`. The saved notice from M13 Task 14 shows it as a second line and stays up 6 s.

**Tech Stack:** Flutter 3.47, Dart ^3.13, flutter_bloc, fpdart, sqflite (`sqflite_common_ffi` in tests). No new packages.

**Spec:** `docs/superpowers/specs/2026-11-27-entry-guard-design.md` (approved 2026-11-27). It plugs into M13's plan, `docs/superpowers/plans/2026-11-27-paid-for-others.md`, Tasks 9, 10 and 14.

**Prerequisite:** M13 Tasks 9, 10 and 14 are merged: `HisaabSnackbar.secondAction`, `AddEntryFinished.saved: Option<Entry>`, and `SavedNotice.show`. Branch `entry-guard` from that commit. Don't start earlier.

**Execution (owner, 2026-11-27):** native, using superpowers:executing-plans in one session, then one whole-branch review. Start once M13 Task 14 is done.

## Global Constraints

- Money is `int` paise in `Money`. Display only through `MoneyFormatter` / `context.money`, and never show paise.
- Every user-facing string goes in `lib/l10n/app_en.arb`, then run `flutter gen-l10n`. Never use "transaction", "debit/credit", "budget period" or "Oops". The copy must not judge the spend (D9).
- Never add a tap, a field or a dialog to Add → digits → Next → tile, and never move anything on it (CLAUDE.md entry speed, D4).
- Use tokens only: `HisaabColors`, the theme `TextTheme`, `AppIcon`, `Haptics`. No marigold, red or green on the guard line.
- Nothing about a guard result is stored or logged (NFR-3).
- The constants are fixed by the spec: **10×** (`unusualFactor`), **20** entries (`historySize`), **at least 5** (`minHistory`), **120 s** (`doubleWindow`), **6 s** on screen for a notice with a guard line.
- Compare on `Entry.paid`, what was typed (D227), never `Entry.amount`.
- Blocs use sealed events, `droppable()` for saves, and no Cubits. Use hand-written fakes, no mocking library.
- Existing tests are the contract. The only allowed edits are mechanical: a new constructor fake, or a new field with a default. List each one in the report.
- Commit only when the owner has said to commit this work.

## Review Focus

1. **The guard read fails** (DB error) → the save still finishes and the notice shows with no line, and nothing is surfaced. Task 4 pins this.
2. **An entry split later** → the history compares its `paid`, not your part, so a ₹2,400 dinner split 4 ways still counts as ₹2,400. Task 3 pins this.
3. **Engine-posted bills and *Used* entries in the same category** (rent in *Home*) never count toward the typical amount. Task 2 pins this.
4. **Two quick saves of the same amount in different categories** → not a double. Task 3 pins this.
5. **TalkBack** reads the second line as part of the notice, with the amount in words. Task 5 pins this.

---

### Task 1: Docs and strings

**Files:**
- Modify: `docs/SPEC.md` (new BR-26 after BR-25; one line under FR-PO-1; rows E186–E192), `docs/DECISIONS.md` (D233), `docs/UI_DESIGN.md` (the snackbar paragraph at line ~212: a notice may carry one detail line in `bodySmall`, still `bg` on `inverse`, 6 s), `lib/l10n/app_en.arb`, `docs/design-research/case-studies/41-uses-of-logged-spending-proposal.md` (outcome line: "§2A approved as D233, BR-26"), `docs/design-research/README.md` (row 41's outcome)

- [ ] **Step 1:** Write BR-26 from the design's "The rule" section, word for word on the numbers. Add the edge-case rows:
  - E186: fewer than 5 → no line.
  - E187: exactly 10× → unusual.
  - E188: 120 s → double; 121 s → not.
  - E189: both true → double.
  - E190: pill add twice → double.
  - E191: backdated double → still double.
  - E192: split history entry → compared on paid.
- [ ] **Step 2:** Add ARB keys, each with `@` descriptions citing BR-26:
  - `guardUsually`: "Usually about {amount}"
  - `guardUsuallySpoken`: "Usually about {amount}" (amount in words)
  - `guardSameAsMoment`: "Same as one a moment ago"
- [ ] **Step 3:** Ask the `design-content` agent to review the two lines against D9 and the banned words. Apply its wording, and update the spec and UI_DESIGN to match.
- [ ] **Step 4:** Run `flutter gen-l10n && flutter analyze`. Expected: `No issues found!`
- [ ] **Step 5:** Commit: `docs(guard): BR-26 entry guard spec, D233 and strings`

### Task 2: Ledger read of recent typed spending

**Files:**
- Modify: `lib/ledger/data/datasource/entries_local_data_source.dart`, `lib/ledger/domain/repository/ledger_repository.dart`, `lib/ledger/data/repository/ledger_repository_impl.dart`, `test/helpers/fakes/fake_ledger_repository.dart`
- Test: `test/ledger/data/repository/ledger_repository_impl_test.dart` (add a group)

**Interfaces:**
- Produces:
  - Data source: `Future<List<EntryModel>> recentTypedSpent(int categoryId, int limit)`
  - Repository: `TaskEither<Failure, List<Entry>> recentTypedSpent(int categoryId, {required int limit})`. It returns *Spent* entries in that category with `recurring_id` and `saving_id` both null, newest `created_at` first (ties: higher id first), at most `limit`, with shares attached like `entriesBetween`.
  - Fake: the same filter and order over its in-memory list.

- [ ] **Step 1: Failing tests** (real SQLite via ffi):
  - `recentTypedSpent skips bill and Used entries`: a rule-posted *Spent* in the category and a *Used* entry are absent.
  - `recentTypedSpent orders by created_at, not date`: an entry backdated to last week but saved last returns first.
  - `recentTypedSpent respects limit and category`: 25 entries in Food and 3 in Chai, with limit 21, gives 21 Food entries.
  - `recentTypedSpent attaches shares`: a split entry's `paid` equals the typed amount.
- [ ] **Step 2:** Run `flutter test test/ledger/data/repository/ledger_repository_impl_test.dart`. Expected: FAIL (method not defined).
- [ ] **Step 3:** Implement with `_selectWithKey` plus `WHERE` on category, kind *spent*, `recurring_id IS NULL`, `saving_id IS NULL`, `ORDER BY created_at DESC, id DESC LIMIT ?`. Map it as `entriesBetween` does. Mirror it in the fake.
- [ ] **Step 4:** Run the same command. Expected: PASS.
- [ ] **Step 5:** Commit: `feat(ledger): read a category's recent typed spending`

### Task 3: `EntryGuard` and `CheckEntry` (TDD)

**Files:**
- Create: `lib/add_entry/domain/entry_guard.dart`, `lib/add_entry/domain/guard_note.dart`, `lib/add_entry/domain/usecase/check_entry.dart`
- Modify: `lib/add_entry/add_entry.dart` (exports)
- Test: `test/add_entry/domain/entry_guard_test.dart`, `test/add_entry/domain/usecase/check_entry_test.dart`

**Interfaces:**
- Consumes: `LedgerRepository.recentTypedSpent` (Task 2).
- Produces:
  - `sealed class GuardNote extends Equatable`, with `final class UnusualAmount extends GuardNote { final Money typical; }` and `final class SameAsMoment extends GuardNote {}`
  - `abstract final class EntryGuard` with constants `unusualFactor = 10`, `historySize = 20`, `minHistory = 5`, `doubleWindow = Duration(seconds: 120)`, and `static Option<GuardNote> check(Entry saved, List<Entry> recent)`
  - `final class CheckEntry implements UseCase<Option<GuardNote>, Entry>`. It reads `recentTypedSpent(saved.categoryId, limit: EntryGuard.historySize + 1)` and returns `EntryGuard.check`. It is only called for a new *Spent* entry.

- [ ] **Step 1: Failing `EntryGuard` tests.** Build entries with `createdAt` from a fixed `DateTime(2026, 10, 26, 10)`. Name each test after its case and assert the exact `Option`:
  - `four entries of 2000 paise, saved 20000 → none()` (fewer than 5 once `saved` is excluded by id)
  - `five of 2000, saved 20000 → some(UnusualAmount(Money(2000)))`
  - `five of 2000, saved 19999 → none()`
  - `history 1000,1000,2000,2000,9000,9000 → typical is lower middle 2000; saved 20000 → unusual`
  - `one 500000 outlier among nine 2000 → typical 2000`
  - `the saved entry itself in recent is ignored` (same id)
  - `only the newest 20 of 21 others count` (the 21st, oldest, is 1, and dropping it keeps the median)
  - `same paid, created 120 s earlier → some(SameAsMoment())`; `121 s → none()`
  - `same paid but created after saved → none()` (only earlier entries count)
  - `double and unusual both true → SameAsMoment`
  - `history entry split (amount 600, shares 1800) compared on paid 2400`
- [ ] **Step 2: Failing `CheckEntry` tests** with `FakeLedgerRepository`: it asks for `limit: 21` and the saved entry's category, and a repository `Left` passes through as `Left`.
- [ ] **Step 3:** Run `flutter test test/add_entry/domain`. Expected: FAIL.
- [ ] **Step 4:** Implement. Median over `paid.amountMinor` sorted ascending, at index `(n - 1) ~/ 2`. Unusual when `saved.paid >= typical * unusualFactor`. Double when another entry has equal `paid` and `0 <= saved.createdAt.difference(other.createdAt) <= doubleWindow`. Check the double first.
- [ ] **Step 5:** Run the same command. Expected: PASS.
- [ ] **Step 6:** Commit: `feat(add_entry): entry guard spots likely typos and doubles (BR-26)`

### Task 4: The Add tray carries the note

**Files:**
- Modify: `lib/add_entry/presentation/bloc/add_entry_bloc.dart`, `add_entry_state.dart`, the add_entry DI registration (where `AddEntryBloc` is built in `lib/app/routes.dart` / `lib/core/di/`)
- Test: `test/add_entry/presentation/bloc/add_entry_bloc_test.dart` (add cases)

**Interfaces:**
- Consumes: `CheckEntry` (Task 3); `AddEntryFinished.saved` (M13 Task 10).
- Produces: `AddEntryFinished.note: Option<GuardNote>`, default `none()`. Props are unchanged when it's `none()`, using the same trick as `saved`. `AddEntryBloc` takes `required CheckEntry checkEntry`.

- [ ] **Step 1: Failing bloc tests:**
  - A tile save of 20000 in a category with five 2000s finishes with `note: some(UnusualAmount(Money(2000)))`.
  - A *Got* save and an edit save → `note: none()`, and `CheckEntry` is never called (count reads on the fake).
  - The *your usual* pill save of the same amount twice within 120 s → second finish has `some(SameAsMoment())`.
  - **Review Focus 1:** the fake's `recentTypedSpent` returns `Left` → the tray still finishes with `saved: Some(entry)`, `note: none()`.
- [ ] **Step 2:** Run `flutter test test/add_entry/presentation/bloc`. Expected: FAIL.
- [ ] **Step 3:** Implement. After a successful new *Spent* save, run `checkEntry(entry)` and fold `Left` to `none()` before emitting `AddEntryFinished`. Keep the existing `droppable()` save transformer.
- [ ] **Step 4:** Run the same command. Expected: PASS, and existing bloc tests are untouched apart from the new constructor fake.
- [ ] **Step 5:** Commit: `feat(add_entry): the finished tray carries the guard note`

### Task 5: Snackbar detail line and longer stay

**Files:**
- Modify: `lib/core/widgets/hisaab_snackbar.dart`, `lib/core/widgets/hisaab_snackbar_bar.dart`, `lib/core/widgets/hisaab_snackbar_host.dart`
- Test: `test/core/widgets/hisaab_snackbar_bar_test.dart`, `test/core/widgets/hisaab_snackbar_host_test.dart` (add cases)

**Interfaces:**
- Produces:
  - `HisaabSnackbar.detail: String?`, shown under `message` in `bodySmall`, same colour as the message.
  - `HisaabSnackbar.visibleFor: Duration?`. The host uses `snackbar.visibleFor ?? HisaabSnackbarHost.visibleFor`.
  - `HisaabSnackbarHost.visibleForWithDetail = Duration(seconds: 6)`.

- [ ] **Step 1: Failing tests:**
  - `detail renders under the message`
  - `no detail → the layout matches today` (existing golden or size checks pass)
  - `visibleFor 6 s: still shown at 5.9 s, gone at 6.1 s`
  - `with accessibleNavigation the bar stays past 6 s` (D105)
  - **Review Focus 5:** the semantics label (message plus detail) is read as one node.
  - At 320dp and 2× text, both lines wrap, and Split and Undo stay ≥ 48dp.
- [ ] **Step 2:** Run `flutter test test/core/widgets`. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the same command. Expected: PASS.
- [ ] **Step 5:** Commit: `feat(core): snackbar can carry a detail line and stay longer`

### Task 6: Wiring the notice

**Files:**
- Modify: `lib/split/presentation/widgets/saved_notice.dart`, `lib/habits/presentation/widgets/usual_added_notice.dart`, `lib/app/routes.dart` (pass `finished.note`)
- Create: `lib/add_entry/presentation/guard_words.dart` (maps a `GuardNote` to its line and spoken line through `context.l10n` and `context.money`)
- Test: `test/split/presentation/widgets/saved_notice_test.dart`, `test/habits/presentation/widgets/usual_added_notice_test.dart`, `test/app/app_shell_test.dart` (add cases)

**Interfaces:**
- Consumes: `AddEntryFinished.note` (Task 4); `HisaabSnackbar.detail` and `visibleFor` (Task 5).
- Produces:
  - `SavedNotice.show(..., Option<GuardNote> note = const None())`, and the same named parameter on the usual-added notice.
  - When `some`, the notice sets `detail`, extends `semanticsLabel` with the spoken line, and sets `visibleFor: HisaabSnackbarHost.visibleForWithDetail`.

- [ ] **Step 1: Failing tests:**
  - `UnusualAmount(Money(2000))` shows "Saved ₹20,000 to Chai" over "Usually about ₹20".
  - `SameAsMoment` shows its line.
  - `none()` shows one line and stays 4 s.
  - The usual-added notice shows the double line.
  - **App shell with `fake_services`:** seed Chai with five ₹20 entries. Add → 2000 → Next → Chai → the line "Usually about ₹20" shows → Undo → the entry is gone and Home's hero is back to its earlier value.
- [ ] **Step 2:** Run `flutter test test/split test/habits test/app`. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the same command. Expected: PASS.
- [ ] **Step 5:** Commit: `feat(guard): saved notice says when an amount looks off (BR-26)`

### Task 7: Verify and document

**Files:**
- Modify: `docs/features/add-entry/` (add the next numbered file, `NN-entry-guard.md`, with the `document-feature` skill)

- [ ] **Step 1:** Run `flutter gen-l10n && flutter analyze`. Expected: `No issues found!`
- [ ] **Step 2:** Run `flutter test`. Expected: all pass.
- [ ] **Step 3:** Run `scripts/changed_lines_coverage.sh <M13-Task-14 commit>`. Expected: ≥ 90%. List every uncovered line with a reason.
- [ ] **Step 4:** On a device, use the `live-app-inspection` skill to walk the app-shell case in light and dark at 2× text. Screenshot the two-line notice.
- [ ] **Step 5:** Write the feature doc, then commit: `docs(add-entry): entry guard`
