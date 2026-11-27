# Paid for others Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a user split a *Spent* entry with named people, count only their own part as spending, and track and settle who still owes them.

**Architecture:** Shares, people and paybacks are three new tables (schema v8). The ledger feature owns them: `Entry.amount` becomes the user's own part (others' shares are subtracted when read), so every spending reader stays correct untouched. Only `GetCycleSummary`/`SafeToSpend` use the paid amount, and they add the new pool terms `O_t` and `G`. Presentation lives in a new `lib/split/` feature (as `lib/fix/` does for *Fix my number*). Its domain stays in `lib/ledger/`.

**Tech Stack:** Flutter 3.47, Dart 3.13, flutter_bloc + bloc_concurrency, fpdart, sqflite (+ sqflite_common_ffi in tests), gen-l10n.

**Spec:** `docs/superpowers/specs/2026-11-27-paid-for-others-design.md` (BR-25, FR-PO-1 to 6, E168–E185, D225–D232). Mockup: `docs/design/mockups/55-paid-for-others.html` (recommended options; E1 on every *Spent* save).

## Global Constraints

- Money is `int` paise in `Money`. Display only through `MoneyFormatter` / `context.money`, and never show paise.
- "Today" comes from the injected `Clock`. Pool maths stays in `SafeToSpend`.
- Every user-facing string goes in `lib/l10n/app_en.arb`, then run `flutter gen-l10n`. Never use "transaction", "debit/credit", "budget period" or "Oops".
- Use tokens only: `HisaabColors`, the theme `TextTheme`, Hugeicons via `AppIcon`, and the `Haptics` wrapper. Marigold appears only on the act key of each sheet (Done, Got it back, Save) and nowhere else. No red or green.
- Never add a tap or a field to Add → digits → Next → tile. The new edit-tray row appears only in **edit** trays.
- No new packages.
- Blocs use sealed events, `restartable()` for loads and `droppable()` for saves, and no Cubits.
- Existing tests are the contract. The only allowed edits are mechanical: adding a new required fake to a constructor, or a new field with a default. List each one in the report.
- Each new screen is tested at the `TestWindows` sizes and at 2× text (E183).
- The repo has **no `.git`** today (`git log` fails), so `scripts/changed_lines_coverage.sh` can't diff. Ask the owner whether to `git init` before Task 15. Commit only when asked.

## Review Focus

1. **Your part ₹0** (a whole entry paid for others): Spends, the today bar and Ask AI must handle a ₹0 entry without dividing by zero or dropping the row. Test this in Task 2 (mapper) and Task 13 (entry row shows ₹0 with "₹600 paid · split with 1").
2. **A deleted split entry with paybacks already made**: the balance goes ≤ 0, the person leaves Coming back, and Undo restores the shares. Test this in Task 2 (restore re-inserts shares) and Task 6 (`balances` drops people at or below ₹0).
3. **An entry split on an earlier day**: today's pool is unchanged and only the pace moves (E174). Test this in Task 5.
4. **A payback against a last-cycle entry** lands in this cycle's `G` (E177). Test this in Task 5.
5. **Undo of a payback or a write-off restores the pool exactly** (E179). Test this in Task 8 by comparing `GetCycleSummary` before, after and after Undo against the fake ledger.

---

### Task 1: Docs, strings and schema v8

**Files:**
- Modify: `docs/SPEC.md` (§1.2 remove "and splitting"; add `### BR-25 Paid for others (D225 to D232)` after BR-24 with spec §3–4 verbatim; add `### 4.10 Paid for others (FR-PO)` with spec §5; append E168–E185 to §5)
- Modify: `docs/DECISIONS.md` (append rows D225–D232 from spec §8)
- Modify: `docs/PLAN.md` (append row `M13 Paid for others`, citing BR-25, FR-PO, D225–D232, migration 008, schema v8, no new package)
- Modify: `docs/UI_DESIGN.md` (a §5 subsection "Paid for others" pointing at mockup 55 and listing the components reused: slip, keypad sheet route, due-soon row shape, `HisaabChip`)
- Modify: `lib/l10n/app_en.arb`
- Create: `lib/core/db/migrations/migration_008_paid_for_others.dart`
- Modify: `lib/core/db/migrations/migrations.dart`, `lib/core/db/db_schema.dart`
- Test: `test/core/db/migrations/migration_008_paid_for_others_test.dart`

**Interfaces:**
- Produces: `Tables.people`, `Tables.entryShares`, `Tables.paybacks`; `PeopleColumns {id, name, lastUsedAt}`, `EntryShareColumns {entryId, personId, amountMinor}`, `PaybackColumns {id, personId, amountMinor, date, createdAt}`; `migration008PaidForOthers(DatabaseExecutor db)`; `AppDatabase.schemaVersion == 8`.
- ARB keys (draft copy from spec §5):
  - `savedTo` "Saved {amount} to {category}"
  - `split` "Split"
  - `someForOthers` "Some was for others"
  - `splitWith` "Split with {count}"
  - `splitTitle` "Who was it for?"
  - `splitYou` "You"
  - `splitYourShare` "Your share"
  - `splitTakesDifference` "Takes the difference"
  - `comesBackToYou` "{amount} comes back to you"
  - `addName` "Name"
  - `theirName` "Their name"
  - `done` (reuse it if it already exists)
  - `paidSplitDetail` "{category} · {paid} paid · split with {count}"
  - `comingBackLine` "{amount} to come back from {count, plural, =1{{name}} other{{count} people}}"
  - `comingBackTitle` "Coming back"
  - `comingBackTotalLabel` "To come back to you"
  - `comingBackFrom` "from {count, plural, =1{1 person} other{{count} people}} · not counted as your spending"
  - `comingBackRowDetail` "{names} · since {date}"
  - `comingBackHint` "Tap a name when they pay you back."
  - `comingBackEmpty` "Nobody owes you anything right now."
  - `comingBackEyebrow` "COMING BACK FROM {name}"
  - `partOf` "{amount} of {total}"
  - `gotItBack` "Got it back"
  - `wontPay` "Won't pay"
  - `gotBackQuestion` "How much did {name} give?"
  - `allOfIt` (reuse)
  - `stillToComeBack` "{amount} still to come back"
  - `allBack` "All back"
  - `gotFrom` "Got {amount} from {name}"
  - `wontPayTitle` "{name} won't pay?"
  - `wontPayBody` "The {amount} becomes your own spending."
  - `countAsMine` "Count it as mine"
  - `keepWaiting` "Keep waiting"
  - `countedAsYours` "{amount} counted as yours"
  - `paidForOthersRow` "Paid for others"
  - `toComeBack` "{amount} to come back"
  - `nothingToComeBack` "Nothing to come back"
  - plus a `…Spoken` twin for each line that carries an amount, as existing keys do.

- [ ] **Step 1: Write the failing migration test.** Open an ffi database at v7 (`test/helpers/test_database.dart`), run `migration008PaidForOthers`, and assert:
  - the three tables exist;
  - inserting `people(name: 'Rahul')` then `'rahul'` throws (unique NOCASE);
  - a 21-character name throws (CHECK);
  - `entry_shares.amount_minor = 0` throws;
  - `(entry_id, person_id)` duplicate throws;
  - `paybacks.amount_minor = 0` throws;
  - a fresh open reports `schemaVersion == 8`;
  - **E184:** `BackupLocalDataSource.upgrade(7, v7Rows)` returns the three new tables empty, and every v7 row is kept. Add this case to `test/backup/data/datasource/backup_local_data_source_test.dart`.
- [ ] **Step 2:** Run `flutter test test/core/db/migrations/migration_008_paid_for_others_test.dart`. Expected: FAIL (undefined function).
- [ ] **Step 3:** Implement the migration with spec §6's SQL, using the `Tables`/column constants. Append it to the migrations list.
- [ ] **Step 4:** Add the ARB keys, then run `flutter gen-l10n`.
- [ ] **Step 5:** Update the four docs.
- [ ] **Step 6:** Run the test. Expected: PASS. Then run `flutter analyze`. Expected: clean.

### Task 2: Entry carries shares; your part is `amount`

**Files:**
- Create: `lib/ledger/domain/entities/entry_share.dart`
- Modify: `lib/ledger/domain/entities/entry.dart`, `lib/ledger/data/model/entry_model.dart`, `lib/ledger/data/mapper/entry_mapper.dart`, `lib/ledger/data/datasource/entries_local_data_source.dart`, `lib/ledger/data/repository/ledger_repository_impl.dart`, `lib/ledger/ledger.dart`
- Modify: `test/helpers/fakes/fake_ledger_repository.dart`
- Test: `test/ledger/data/mapper/entry_mapper_test.dart` (add cases), `test/ledger/data/repository/ledger_repository_impl_test.dart` (add cases)

**Interfaces:**
- Produces:
  - `final class EntryShare extends Equatable { const EntryShare({required int personId, required Money amount}); }`
  - `Entry.shares: List<EntryShare>`, default `const []`
  - `Money get othersPart` (the sum of shares)
  - `Money get paid` (`amount + othersPart`)
  - `bool get isSplit` (`shares.isNotEmpty`)
  - `bool get isSplittable` (spec §4.1: kind spent, no `recurringId`, not `isNotLogged`)
  - `Entry.draft` now uses `paid`
  - `Entry.amount` is **your part**
  - `EntryMapper.toEntity(EntryModel model, {List<EntryShare> shares = const []})`
  - `EntryModel` keeps the stored (paid) `amountMinor`
  - `EntriesLocalDataSource.sharesFor(List<int> entryIds) → Future<List<({int entryId, int personId, int amountMinor})>>`
  - `delete` and `insertWithShares` run in one transaction

- [ ] **Step 1: Write failing tests.**
  - **Mapper:** a paid ₹2,400 row with shares 600 × 3 maps to `amount == Money.fromMajor(600)`, `paid == 2400`, `othersPart == 1800` and `draft.amount == 2400`.
  - **Mapper, ₹0:** shares summing to the paid amount give `amount == Money.zero`.
  - **Repository (ffi DB):** insert an entry plus shares rows, then `entriesBetween` returns it with its shares. Then `delete(id)` removes the shares rows, and `restore(entry)` brings back the entry and its shares exactly (Review Focus 2).
  - **Repository, edit:** `replace(id, draft)` leaves shares untouched.
- [ ] **Step 2:** Run the tests. Expected: FAIL.
- [ ] **Step 3: Implement.**
  - `between`/`byId` read shares with one `WHERE entry_id IN (...)` query per read, never one query per row, and group them by entry.
  - `delete` deletes shares then the entry inside `_db.transaction`.
  - `restore` inserts the entry and its shares in one transaction.
  - Mapper: `amount = paid − sum(shares)`.
- [ ] **Step 4:** Update `FakeLedgerRepository` so a stored `Entry` keeps its `shares` through `entriesBetween`, `delete` and `restore`. Entries built in existing tests have no shares, so nothing else changes.
- [ ] **Step 5:** Run `flutter test test/ledger` and then the whole suite. Expected: PASS with no existing test edited.

### Task 3: Paybacks read through the ledger

**Files:**
- Modify: `lib/ledger/domain/repository/ledger_repository.dart`, `lib/ledger/data/datasource/entries_local_data_source.dart`, `lib/ledger/data/repository/ledger_repository_impl.dart`, `test/helpers/fakes/fake_ledger_repository.dart`
- Test: `test/ledger/data/repository/ledger_repository_impl_test.dart`

**Interfaces:**
- Produces:
  - `TaskEither<Failure, List<DatedAmount>> LedgerRepository.paidBackBetween(CalendarDate from, CalendarDate to)`. Reuse the existing `DatedAmount` record from `saving_caps.dart` if it is public; otherwise create `final class PaidBack(date, amount)` in `entities/paid_back.dart`. Use the same type in Task 5.
  - `FakeLedgerRepository.paidBack: List<...>`, mutable and default empty.

- [ ] **Step 1: Failing test.** Insert three paybacks rows dated 3 Oct, 10 Oct and 4 Nov. `paidBackBetween(4 Oct, 3 Nov)` returns only the 10 Oct one. An empty table gives an empty list.
- [ ] **Step 2:** Run it. Expected: FAIL.
- [ ] **Step 3:** Implement. The data source does `SELECT date, amount_minor FROM paybacks WHERE date BETWEEN ? AND ?`. The repository parses dates with `CalendarDate.parse`; an unreadable date gives `InvalidDataFailure`.
- [ ] **Step 4:** Run the tests. Expected: PASS.

### Task 4: `SafeToSpend` pool with `O_t` and `G`

**Files:**
- Modify: `lib/ledger/domain/entities/cycle_inputs.dart`, `lib/ledger/domain/safe_to_spend.dart`
- Test: `test/ledger/domain/safe_to_spend_test.dart` (add a `group('paid for others (BR-25)')`)

**Interfaces:**
- Produces:
  - `CycleInputs.sharedToday` (`O_t`, default `Money.zero`)
  - `CycleInputs.paidBack` (`G`, default `Money.zero`)
  - `_pool = I + G − K − B − S_prev − R_t − F_t − O_t`

- [ ] **Step 1: Failing tests (spec §4.2 table).** Use the worked-example inputs with `cycle` = 4 Oct to 3 Nov and today = 26 Oct, so `spentBefore` etc. produce P = 16,650.
  - `spentToday 1,020` + `sharedToday 1,800` → `todayShare == 1,650` and `safeToSpend == 630`.
  - Adding `paidBack 600` → `todayShare == 1,716` and `safeToSpend == 696`.
  - `sharedToday` alone never enters `spentToday`: the state is `OnTrack`, not `OverToday`.
- [ ] **Step 2:** Run them. Expected: FAIL (no named parameter).
- [ ] **Step 3:** Add both fields to the constructor, the props and the dartdoc, and update `_pool`.
- [ ] **Step 4:** Run them. Expected: PASS, and all existing `safe_to_spend` tests still PASS.

### Task 5: `GetCycleSummary` sums paid, your part, `O_t` and `G`

**Files:**
- Modify: `lib/ledger/domain/usecase/get_cycle_summary.dart`
- Test: `test/ledger/domain/usecase/get_cycle_summary_test.dart` (add a group)

**Interfaces:**
- Consumes: `Entry.paid`, `Entry.othersPart`, `LedgerRepository.paidBackBetween`.
- Produces, in `_DayTotals.inputs`:
  - `spentBefore` sums `paid`
  - `spentToday` and `paceSpentBefore` sum `amount` (your part)
  - `sharedToday` sums `othersPart` of typed spent entries dated that day
  - `paidBack` = paybacks dated from cycle start to that day. `_asItStood` passes the payback list so a past day sees only paybacks up to it.

- [ ] **Step 1: Failing tests** with `FakeLedgerRepository` and `FakeClock(26 Oct 2026)`, the README worked example plus a Dinner entry of paid ₹2,400 with three ₹600 shares dated today:
  - The hero is ₹630 (`todayShare 1,650`, `spentToday 1,020`).
  - With `paidBack` [26 Oct ₹600], the hero is ₹696.
  - **E174:** the same dinner dated 25 Oct leaves today's `pool` equal to the unsplit case, and `paceSpentBefore` drops by 1,800.
  - **E177:** a payback dated 26 Oct is in `G` whatever cycle its entry was in.
  - **Week:** yesterday rebuilt with `_asItStood` excludes a payback dated today.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement. Fetch `paidBackBetween(cycle.start, cycle.end)` in `_summarise` and carry it in `_Data`. Filter by date `<= day` in `inputs`.
- [ ] **Step 4:** Run `flutter test test/ledger test/home test/spends test/shortcuts`. Expected: PASS. Investigate any changed number in an existing test as a bug in this task.

### Task 6: Pure split maths

**Files:**
- Create: `lib/ledger/domain/split_maths.dart`, `lib/ledger/domain/coming_back.dart`, `lib/ledger/domain/entities/person.dart`, `lib/ledger/domain/entities/person_balance.dart`, `lib/ledger/domain/entities/owed_item.dart`, `lib/ledger/domain/entities/share_record.dart`, `lib/ledger/domain/entities/payback.dart`
- Test: `test/ledger/domain/split_maths_test.dart`, `test/ledger/domain/coming_back_test.dart`

**Interfaces:**
- Produces:
  - `Person(id, name, lastUsedAt)`
  - `Payback(id, personId, amount, date)`
  - `ShareRecord(entryId, personId, amount, date, categoryId, note)`: one share with its entry's facts
  - `OwedItem(record, outstanding)`
  - `PersonBalance(person, owed, items: List<OwedItem>, since)`
  - `SplitMaths.maxPeople = 9`
  - `SplitMaths.even(Money paid, List<int> personIds) → List<EntryShare>`: floor each to whole rupees
  - `SplitMaths.withShare(Money paid, List<EntryShare> shares, int personId, Money amount) → Option<List<EntryShare>>`: None when your part would go below 0
  - `SplitMaths.canAdd(Money paid, int currentCount) → bool`: count < 9 and `floor(paid / (count + 2)) >= ₹1`
  - `ComingBack.balances(List<Person> people, List<ShareRecord> shares, List<Payback> paybacks) → List<PersonBalance>`: positive balances only, ordered by `owed` descending, then by name
  - `ComingBack.writeOff(PersonBalance balance) → List<({int entryId, Money newAmount})>`: newest first, by the still-owed amount

- [ ] **Step 1: Failing tests (tables):**
  - `even(2,400, [r, p, a])` gives 600 × 3. **E168:** `even(1,000, [r, p])` gives 333 × 2, and your part is 334.
  - `even(₹0, ...)` and an empty list give `[]`.
  - `withShare(2,400, even shares, rahul, 300)` gives Rahul 300 with the others unchanged. 2,401 gives None (**E170**). Exactly the amount that leaves your part at ₹0 gives Some.
  - `canAdd(₹5, 4)` is true and `canAdd(₹5, 5)` is false (**E169**). `canAdd(big, 9)` is false.
  - `balances`: Rahul's shares Movie 18 Oct 600, Cab 22 Oct 300 and Dinner 26 Oct 600, with a payback of 1,000, give owed 500. Items are Movie 0 (cleared), Cab 0 and Dinner 500 of 600, and `since == 18 Oct`. Ties on date order by entry id.
  - A person whose paybacks are ≥ their shares is absent (Review Focus 2). Several people sort by owed descending.
  - `writeOff` (**E178**): after the 1,000 payback, it reduces Dinner from 600 to 100, newest first. Without a payback, it gives Dinner 0, Cab 0 and Movie 0.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement as pure static functions with `fold`/`map`, no mutation.
- [ ] **Step 4:** Run them. Expected: PASS with 100% branch coverage of both files.

### Task 7: `SharesRepository`

**Files:**
- Create: `lib/ledger/domain/repository/shares_repository.dart`, `lib/ledger/data/datasource/shares_local_data_source.dart`, `lib/ledger/data/repository/shares_repository_impl.dart`, `lib/ledger/data/mapper/shares_mapper.dart`, `test/helpers/fakes/fake_shares_repository.dart`
- Modify: `lib/ledger/data/repository/ledger_repository_impl.dart` (add public `void notifyChanged()`), `lib/ledger/di/ledger_module.dart`
- Test: `test/ledger/data/repository/shares_repository_impl_test.dart`

**Interfaces:**
- Produces (every write calls `onChanged`, so `LedgerRepository.changes` emits):
  - `people() → TaskEither<Failure, List<Person>>`, ordered by `last_used_at` descending
  - `personNamed(String name) → TaskEither<Failure, Person>`: trims, finds ignoring case or inserts, and stamps `last_used_at`. An empty or 21+ character name gives `InvalidNameFailure` (a new failure in `ledger_failures.dart`).
  - `setShares(int entryId, List<EntryShare> shares) → TaskEither<Failure, Unit>`: replaces all of the entry's shares in one transaction and stamps the people's `last_used_at`
  - `shareRecords() → TaskEither<Failure, List<ShareRecord>>`: a join with `transactions`
  - `paybacks() → TaskEither<Failure, List<Payback>>`
  - `addPayback(int personId, Money amount, CalendarDate date) → TaskEither<Failure, Payback>`
  - `deletePayback(int id) → TaskEither<Failure, Unit>`
  - `setShareAmounts(List<({int entryId, int personId, Money amount})> changes) → TaskEither<Failure, Unit>`: deletes a row when the amount is 0, in one transaction
  - `SharesRepositoryImpl({required SharesLocalDataSource source, required Clock clock, required VoidCallback onChanged})`
  - DI registers it with `onChanged: ledgerImpl.notifyChanged`.

- [ ] **Step 1: Failing ffi tests for each method:**
  - happy path;
  - **E171** (`personNamed('rahul')` returns the existing Rahul's id);
  - **E185** (21 characters gives `InvalidNameFailure`);
  - `setShares` replaces rather than appends, and an empty list clears the split;
  - a write emits once on the `onChanged` counter;
  - a thrown `DatabaseException` maps to `DatabaseFailure`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement. Wrap data-source calls with the existing `dbTask`.
- [ ] **Step 4:** Write `FakeSharesRepository` (in-memory lists, a `failure` switch, recorded calls).
- [ ] **Step 5:** Run them. Expected: PASS.

### Task 8: Use cases

**Files:**
- Create in `lib/ledger/domain/usecase/`: `split_entry.dart`, `get_coming_back.dart`, `give_back.dart`, `undo_give_back.dart`, `write_off.dart`, `undo_write_off.dart`, plus `lib/ledger/domain/entities/write_off_outcome.dart`
- Modify: `lib/ledger/domain/usecase/save_entry.dart` (spec §4.4), `lib/ledger/domain/failures/ledger_failures.dart`, `lib/ledger/ledger.dart`, `lib/ledger/di/ledger_module.dart`
- Test: one file per use case under `test/ledger/domain/usecase/`

**Interfaces:**
- Produces:
  - `SplitEntry: UseCase<Unit, SplitEntryParams(entry: Entry, shares: List<EntryShare>)>`. Left `NotSplittableFailure` when `!entry.isSplittable`, `InvalidSplitFailure` when there are more than 9 people, a share is under ₹1, or the shares sum above `entry.paid`. Otherwise it calls `setShares`.
  - `GetComingBack: UseCase<List<PersonBalance>, NoParams>`: `people` + `shareRecords` + `paybacks` → `ComingBack.balances`.
  - `GiveBack: UseCase<Payback, GiveBackParams(balance: PersonBalance, amount: Money)>`. Left `InvalidAmountFailure` when the amount is under ₹1 or above `balance.owed` (**E175**). Dated `Clock.today()`.
  - `UndoGiveBack: UseCase<Unit, Payback>` → `deletePayback`.
  - `WriteOff: UseCase<WriteOffOutcome, PersonBalance>`: computes `ComingBack.writeOff`, stores the old amounts in `WriteOffOutcome(person, amount, previous)` and calls `setShareAmounts`.
  - `UndoWriteOff: UseCase<Unit, WriteOffOutcome>` → `setShareAmounts(previous)`.
  - `SaveEntry`, when replacing a split entry: if the new kind isn't spent, it clears the shares (**E173**). If the sum of shares is above the new amount, it re-splits with `SplitMaths.even` among the same people (**E172**: 2,400 → 1,000 gives 250 × 3). `SaveEntry` gains `required SharesRepository shares`. That mechanical constructor change touches `test/ledger/domain/usecase/save_entry_test.dart` and every other construction site: list them.
- [ ] **Step 1: Failing tests** for every Left and Right above, plus Review Focus 5. With the fake ledger and fake shares: compute the summary, run `GiveBack(600)` → the summary's hero rises, run `UndoGiveBack` → the summary equals the first one. Do the same for `WriteOff`/`UndoWriteOff`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement and register each one in DI.
- [ ] **Step 4:** Run `flutter test test/ledger`. Expected: PASS.

### Task 9: Snackbar with two actions

**Files:**
- Modify: `lib/core/widgets/hisaab_snackbar.dart`, `lib/core/widgets/hisaab_snackbar_bar.dart`
- Test: `test/core/widgets/hisaab_snackbar_bar_test.dart` (add cases)

**Interfaces:**
- Produces: `HisaabSnackbar.secondAction: HisaabSnackbarAction?`. The bar shows `secondAction` before `action` (so Split comes before Undo), each in a 48dp target, and either one closes the bar.

- [ ] **Step 1: Failing widget tests:**
  - both labels render in the order Split, Undo;
  - tapping either one calls its callback once and closes the bar;
  - at 320dp and 2× text, the message wraps and both targets stay ≥ 48dp (`androidTapTargetGuideline`);
  - the existing one-action layout is unchanged (existing tests pass).
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run them. Expected: PASS.

### Task 10: Add tray says what it saved, and offers the edit row

**Files:**
- Modify: `lib/add_entry/presentation/bloc/add_entry_event.dart`, `add_entry_state.dart`, `add_entry_bloc.dart`, `lib/add_entry/presentation/widgets/category_step.dart`
- Create: `lib/add_entry/presentation/widgets/split_row.dart`
- Test: `test/add_entry/presentation/bloc/add_entry_bloc_test.dart` (add cases), `test/add_entry/presentation/widgets/split_row_test.dart`, `test/add_entry/presentation/widgets/category_step_test.dart` (add cases)

**Interfaces:**
- Produces:
  - `AddEntrySplitRequested` (event)
  - `AddEntryFinished.saved: Option<Entry>` (the new *Spent* entry from any save path, None for edits, *Got* and delete)
  - `AddEntryFinished.split: Option<Entry>` (the edited entry when the row was tapped; the tray saves nothing)
  - `EntryForm.canSplit`: editing, `entry.isSplittable`, and the form's amount, kind, date and note equal to the entry's (`paid` for the amount)
  - `SplitRow({required Entry entry, required VoidCallback onTap})`: 48dp `sunk`, people glyph, "Some was for others" or "Split with {n}"

- [ ] **Step 1: Failing bloc tests:**
  - a tile save of a new *Spent* entry finishes with `saved: Some(entry)`;
  - a *Got* save and an edit save give `saved: None`;
  - `canSplit` is false after a digit changes the amount;
  - `AddEntrySplitRequested` finishes with `split: Some(editing)` and `saveEntry` was **not** called.
- [ ] **Step 2: Failing widget tests:**
  - a new tray never shows the row (**entry speed**);
  - an edit tray for a split entry shows "Split with 3";
  - the tiles keep their positions with and without the row: compare `tester.getTopLeft` of Food in a new tray and an edit tray.
- [ ] **Step 3:** Run them. Expected: FAIL.
- [ ] **Step 4:** Implement. Existing `AddEntryFinished` props stay identical when both Options are None, using the same trick as `added`.
- [ ] **Step 5:** Run them. Expected: PASS.

### Task 11: Split sheet (FR-PO-3)

**Files:**
- Create: `lib/split/split.dart` (barrel), `lib/split/presentation/bloc/split_bloc.dart`, `split_event.dart`, `split_state.dart`, `lib/split/presentation/pages/split_sheet.dart`, `lib/split/presentation/widgets/split_slip.dart`, `share_row.dart`, `people_chips.dart`, `name_field.dart`
- Test: `test/split/presentation/bloc/split_bloc_test.dart`, `test/split/presentation/pages/split_sheet_test.dart`

**Interfaces:**
- Consumes: `SharesRepository.people/personNamed`, `SplitEntry`, `SplitMaths`, `Haptics`.
- Produces:
  - `SplitBloc({required Entry entry, required SharesRepository shares, required SplitEntry splitEntry, required Haptics haptics})`
  - events: `SplitStarted`, `SplitPersonToggled(int personId)`, `SplitNameAdded(String name)`, `SplitAmountOpened(int personId)`, `SplitKeyPressed(String key)`, `SplitBackspacePressed`, `SplitDonePressed`
  - states: `SplitLoading`, `SplitEditing(people, picked, shares, editing: Option<int>, failed, rejections)`, `SplitSaving`, `SplitSaved`
  - `SplitSheet.show(BuildContext, SplitBloc) → Future<void>` with `routeName = 'split'`
  - Toggling a person re-splits evenly. A refused toggle (**E169**) or digit (**E170**) bumps `rejections` and plays `Haptics.reject()`.

- [ ] **Step 1: Failing bloc tests:**
  - start, then toggle three people → shares 600 × 3;
  - open Rahul's amount and type 3, 0, 0 → Rahul 300, your part 900;
  - **E170:** typing beyond the amount bumps `rejections`;
  - **E171:** `SplitNameAdded('rahul')` with an existing Rahul picks him;
  - Done calls `SplitEntry` once, even when pressed twice while gated (`droppable`);
  - **E181:** a failed save emits `SplitEditing(failed: true)` with everything kept;
  - an empty pick plus Done clears the split.
- [ ] **Step 2: Failing widget tests:**
  - the slip shows "₹2,400" paid, the rows and "₹1,800 comes back to you";
  - only the Done key uses `signal`;
  - **E183:** at all `TestWindows` sizes and at 2× text on 320×568 with 9 people, there is no overflow and Done stays in the window above the bottom inset;
  - TalkBack: each share row reads "{name}, {amount in words}", and the chips are toggle buttons with `selected`.
- [ ] **Step 3:** Run them. Expected: FAIL.
- [ ] **Step 4:** Implement, reusing `PinnedKeypadBody`, the slip from the bill sheet (`DisplayCard`/slip widgets) and `HisaabChip`.
- [ ] **Step 5:** Run them. Expected: PASS.

### Task 12: Coming back, person slip, Got it back, Won't pay (FR-PO-5, FR-PO-6)

**Files:**
- Create: `lib/split/presentation/bloc/coming_back_bloc.dart`, `coming_back_event.dart`, `coming_back_state.dart`, `lib/split/presentation/pages/coming_back_page.dart`, `person_sheet.dart`, `got_back_sheet.dart`, `wont_pay_sheet.dart`, `lib/split/presentation/widgets/person_row.dart`, `owed_line.dart`, `coming_back_total.dart`
- Test: matching files under `test/split/presentation/`

**Interfaces:**
- Produces:
  - `ComingBackBloc({required GetComingBack get, required GiveBack giveBack, required UndoGiveBack undoGiveBack, required WriteOff writeOff, required UndoWriteOff undoWriteOff, required LedgerRepository ledger, required Haptics haptics})`. It reloads on `ledger.changes` with `restartable()`.
  - events: `ComingBackLoadRequested`, `ComingBackGiven(PersonBalance, Money)`, `ComingBackGiveUndone(Payback)`, `ComingBackWrittenOff(PersonBalance)`, `ComingBackWriteOffUndone(WriteOffOutcome)`
  - states: `ComingBackLoading`, `ComingBackReady(balances, total, notice: Option<ComingBackNotice>)`, `ComingBackFailed`
  - the sealed `ComingBackNotice`: `GotNotice(Payback, name)` | `WrittenOffNotice(WriteOffOutcome)`

- [ ] **Step 1: Failing bloc tests:** load → ready with total 3,300 from 3 people; give 1,000 → notice and reload; undo → back to 3,300; write off → notice; undo → restored; a second give while gated writes once.
- [ ] **Step 2: Failing widget tests:**
  - the page lists Rahul, Amit and Priya largest first with "Movie, Cab, Dinner · since 18 Oct";
  - the empty page shows `comingBackEmpty`;
  - the person slip strikes through cleared lines and shows "₹500 of ₹600";
  - the got-back sheet: *All of it* fills in the owed amount, a digit past the owed amount shakes (**E175**), and the slot line reads "₹500 still to come back" or "All back";
  - won't pay: "Count it as mine" calls write-off;
  - the snackbars carry Undo;
  - `TestWindows` sizes and 2× text.
- [ ] **Step 3:** Run them. Expected: FAIL.
- [ ] **Step 4:** Implement.
- [ ] **Step 5:** Run them. Expected: PASS.

### Task 13: Home line, Settings row, entry row detail (FR-PO-4, FR-PO-5)

**Files:**
- Create: `lib/split/presentation/widgets/coming_back_slot.dart`, `coming_back_row.dart`, `lib/split/presentation/widgets/paid_for_others_settings_row.dart`
- Modify: `lib/home/presentation/pages/home_page.dart` (`comingBackSlot` after `missedLogSlot` in `_nudge`), `lib/app/main_screen.dart` (pass it through), `lib/settings/presentation/pages/settings_page.dart` (a row slot under *Fix my number*, built by routes), `lib/ledger/presentation/widgets/entry_row.dart` (the `paidSplitDetail` second line when `entry.isSplit`)
- Test: `test/split/presentation/widgets/coming_back_slot_test.dart`, `test/home/presentation/pages/home_page_test.dart` (add cases), `test/ledger/presentation/widgets/entry_row_test.dart` (add cases), `test/settings/presentation/pages/settings_page_test.dart` (add cases)

**Interfaces:**
- Consumes: `ComingBackBloc` (one instance provided in `_main`, shared by the slot and the page).
- Produces:
  - `ComingBackSlot({required VoidCallback onOpen})` collapses like `MissedLogSlot` when the total is ₹0.
  - `ComingBackRow` copies `MissedLogRow`'s shape, glyph and chevron. Its text is "₹3,300 to come back from 3 people" or "… from Rahul".

- [ ] **Step 1: Failing tests:**
  - the slot shows only with a positive total;
  - **D232:** a waiting bill, a due-soon bill, a reached line, the install line or a missed-log line each hide the coming-back row (Home only ever shows one line);
  - **Review Focus 1, E182:** the entry row for a split ₹0 entry shows ₹0 and "Food · ₹600 paid · split with 1", spoken correctly;
  - the Settings row shows `toComeBack` or `nothingToComeBack` and calls `onOpen`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run them. Expected: PASS.

### Task 14: Wiring: saved snackbar, split from the edit tray, routes (FR-PO-1)

**Files:**
- Create: `lib/split/presentation/widgets/saved_notice.dart`
- Modify: `lib/app/routes.dart` (`openAddTray` handles `saved` and `split`; `openSplit(context, getIt, entry)`; `openComingBack`; provide `ComingBackBloc`; pass `comingBackSlot` and the Settings row), `lib/habits/presentation/widgets/usual_added_notice.dart` (`secondAction: Split`), `lib/core/di/*` (register `SharesLocalDataSource`, `SharesRepository` and the use cases)
- Test: `test/split/presentation/widgets/saved_notice_test.dart`, `test/habits/presentation/widgets/usual_added_notice_test.dart` (add cases), `test/app/app_shell_test.dart` (add one end-to-end case)

**Interfaces:**
- Produces: `SavedNotice.show(BuildContext, {required Entry entry, required String category, required VoidCallback onSplit, required VoidCallback onUndo})`. It shows "Saved ₹2,400 to Food" with Split and Undo on the nearest `HisaabSnackbarHost`. Its spoken label uses `spokenAmount`. *Undo* calls `DeleteEntry`.

- [ ] **Step 1: Failing tests:**
  - **SavedNotice:** both actions; Undo deletes the entry; Split opens the split route; with TalkBack on, the bar stays until dismissed (D105).
  - **Usual notice:** gains Split, and its Undo is unchanged.
  - **App shell, with `fake_services`:** Add → 2400 → Next → Food → the snackbar shows → Split → pick 3 people → Done → Home's hero reads ₹630, and the coming-back line reads "₹1,800 to come back from 3 people".
  - **Edit tray:** tapping the entry → Next → "Some was for others" opens the split sheet with nothing re-saved.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement the wiring.
- [ ] **Step 4:** Run them. Expected: PASS.

### Task 15: Verify and document

**Files:**
- Create: `docs/features/paid-for-others/01-architecture-overview.md` (with the `document-feature` skill)
- Modify: `docs/design/README.md` (mark 55 "chosen: recommended options + E1 on every Spent save, D225–D232")

- [ ] **Step 1:** Run `flutter gen-l10n && flutter analyze`. Expected: `No issues found!`
- [ ] **Step 2:** Run `flutter test`. Expected: all pass.
- [ ] **Step 3:** Run `scripts/changed_lines_coverage.sh` (needs git; see Global Constraints). Expected: ≥ 90%. List every uncovered line and never-taken branch in the report format from `tests.md`.
- [ ] **Step 4:** Run `flutter run -d <device>` and use the `live-app-inspection` skill to walk the app-shell scenario in light and dark at 2× text. Take screenshots of the split sheet, Home with the line, Coming back and the person slip, and compare them with mockup 55.
- [ ] **Step 5:** Report the coverage, the list of mechanical test edits (Tasks 2 and 8) and any gaps.
