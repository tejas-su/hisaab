# Carry Forward Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Last pay cycle's balance (leftover or shortfall) joins the next cycle's pool automatically, runs on cycle to cycle, and is shown on Spends, in Ask AI and in *Can I afford it?*.

**Architecture:** A new BR-3 term `CF` (`carriedIn`) is computed on every load from one SQL sum over `[carry start, cycle start)`. It is never stored. The carry start is one `settings` key, pinned by Home's load. `SafeToSpend._pool` adds `CF`, so the hero, the rail, the forecast, the week bars, *Fix my number*'s `H` and the widget all follow with no logic of their own. *Can I afford it?* gets a one-off `carryNext` from the BR-7 forecast.

**Tech Stack:** Flutter 3.47 / Dart ^3.13, `flutter_bloc`, `fpdart`, `sqflite` (`sqflite_common_ffi` in tests), gen-l10n.

**Spec:** `docs/superpowers/specs/2026-12-01-carry-forward-design.md` (owner-approved 2026-12-01). Read it before any task.

## Global Constraints

- **Money and dates:** amounts are `int` paise in `Money`, never `double`. Display goes through `MoneyFormatter` `en_IN`, with no paise shown. "Today" comes from `Clock`, and cycle maths from `PeriodCalculator`.
- **No schema change:** the carry start is the `settings` key `carry_start` (`YYYY-MM-DD`). There is no migration and no backup schema bump.
- **Unset carry start:** while `carry_start` is unset, `CF = 0` everywhere.
- **Strings:** every user-facing string goes in `lib/l10n/app_en.arb`, then run `flutter gen-l10n`.
  - Banned words: "transaction", "debit/credit", "budget period", "Oops".
  - Direction is said in words ("from", "short"), never with colour or sign. No red, no green.
- **Architecture:** `lib/ledger/` is imported only through `ledger.dart`. Repository interfaces live in `domain/`, implementations in `data/`, and every interface has a fake in `test/helpers/fakes/`.
- **Tests and checks:**
  - TDD for `SafeToSpend`, `CarryStart`, `Affordability`, use cases and Blocs.
  - Use hand-written fakes and `FakeClock`. Existing tests are the contract, so change code, not tests, except where this plan names a SPEC example being rewritten.
  - Coverage: at least 90% of changed lines. Check with `scripts/changed_lines_coverage.sh main`.
  - `flutter analyze` must be clean.
- **Commits:** commit only when the owner asks. Each task's *Commit* step means "stage, and commit if the owner has said to".

## Review Focus

1. **Upgrader with past fixes:** someone upgrades mid-cycle with old-money *Not logged* *Got* entries in earlier cycles. The hero must not move this cycle, and old fixes must not be counted twice. Test in Task 3.
2. **Back-dated entry into the previous cycle:** today's `A` changes at once, which replaces E6. Test in Task 4.
3. **Payday change (BR-1a bridge):** after the change, `CF` still sums from the carry start to the bridge cycle's start, and changing back restores it exactly. Test in Task 4.
4. **Shortfall larger than the new cycle's money:** *Over for the cycle* from day 1, with "Over by" including the carried part. Test in Task 4.
5. **Restore of an older backup with no `carry_start`:** `CF = 0` until Home's next load pins it by the D39 rule. A backup that has the key keeps it. Test in Task 3.

---

### Task 1: SPEC, DECISIONS and PLAN updates

**Files:**
- Modify: `docs/SPEC.md`. Add **BR-26 Carry forward** after BR-25, written from the design's "The rule" section with its worked example. Edit these:
  - **BR-3:** the formula becomes `P = CF + I − K − B − S_prev − R_t − F_t` (BR-25 terms as they stand), plus a `CF` row in the symbol table.
  - **BR-18:** `H` includes `CF`. Rewrite the guard to the reworded question, and rewrite the day-1 buffer note.
  - **BR-24:** the `carryNext` rules, from the design's *Can I afford it?* bullet.
  - **FR-FX-2 AC-1:** the new title and helper.
  - **The FR-HO over card:** the new copy.
  - **The Spends line (FR-SP):** add it.
  - **E6:** today's `A` now changes.
  - **E77:** rewrite it.
  - **New E-rows:** add one each for the five Review Focus inputs, the waiting bill at cycle end, and the widget's after-payday rows.
- Modify: `docs/DECISIONS.md`. Append D237 (carry forward, running balance, computed term, approach A over B), D238 (carry start: next payday for a fresh install, the current cycle for an upgrader, stored in `settings`), D239 (guard kept and reworded; `carryNext` in BR-24; widget limit accepted). Use the design's reasons and rejected alternatives.
- Modify: `docs/PLAN.md` (milestone row) and `docs/UI_DESIGN.md` (Spends line, Fix sheet copy).

- [ ] **Step 1:** Write the SPEC changes. Every later task cites BR-26 and the E-rows by these IDs.
- [ ] **Step 2:** Write DECISIONS, PLAN and UI_DESIGN.
- [ ] **Step 3:** Check: `grep -n "BR-26" docs/SPEC.md` shows the rule and every cross-reference above. `grep -n "Leave out money from before" docs/SPEC.md` returns nothing.
- [ ] **Step 4: Commit:** `docs: carry forward (BR-26, D237-D239)`.

### Task 2: `LedgerRepository.balanceBetween`

**Files:**
- Modify: `lib/ledger/domain/repository/ledger_repository.dart`, `lib/ledger/data/repository/ledger_repository_impl.dart`, `lib/ledger/data/datasource/entries_local_data_source.dart`, `test/helpers/fakes/fake_ledger_repository.dart`
- Test: `test/ledger/data/repository/ledger_repository_balance_test.dart` (real SQLite via `test/helpers/test_database.dart`)

**Interfaces:**
- Produces: `TaskEither<Failure, Money> balanceBetween(CalendarDate from, CalendarDate before)`. This is the money held from entries dated `from ≤ date < before`, counted as `H` counts them:
  - *Got*: plus, including *Not logged*.
  - *Spent*: minus `amount_minor`. The stored figure is already `paid`, so others' parts are included (D226/D227).
  - *Saved*: minus.
  - *Used* and *cardPaid*: nothing.
  - `paybacks.amount_minor` dated in range: plus.
  - `Left` is `DatabaseFailure`. When `before ≤ from`, the result is `Money.zero`.
- Data source: `Future<int> balanceMinorBetween(String fromIso, String beforeIso)`. One `rawQuery` with a `CASE` on `kind`, plus a second `SUM` on `paybacks`.

- [ ] **Step 1: Write the failing test** `balanceBetween counts got, spent, saved and paybacks, ignores used and card paid, and is half-open`. Seed:
  - inside `[1 Sep, 1 Oct)`: Got 45,000 (salary rule), Got 500 *Not logged*, Spent 1,200 (bill), Spent 300 (split, stored 300), Saved 1,000, Used 2,000, cardPaid 5,000, payback 150 dated 10 Sep;
  - on the bounds: Spent 999 dated 1 Oct (excluded), Got 7 dated 31 Aug (excluded).
  - Assert `₹43,650` (`45,000 + 500 − 1,200 − 300 − 1,000 + 150`).
  - Also assert that `balanceBetween(d, d)` is `Money.zero`.
- [ ] **Step 2:** `flutter test test/ledger/data/repository/ledger_repository_balance_test.dart`. Expected: FAIL (method missing).
- [ ] **Step 3:** Implement the data source query, then the repository method (mapping with `dbTask`). Add `balanceBetween` to `FakeLedgerRepository`, summing its in-memory entries and paybacks with the same rules.
- [ ] **Step 4:** Run the test. Expected: PASS. Then `flutter analyze`. It will name `_ProjectedLedger` as missing the method. Add a temporary `balanceBetween` there that returns `Money.zero`, with a `// why:` saying Task 5 replaces it.
- [ ] **Step 5: Commit:** `Ledger balance between two dates (BR-26)`.

### Task 3: The carry start: stored, resolved, pinned by Home

**Files:**
- Modify:
  - `lib/core/db/db_schema.dart`: `SettingKeys.carryStart = 'carry_start'`.
  - `lib/ledger/domain/entities/budget_settings.dart`: add `final Option<CalendarDate> carryStart` (default `none`), and add it to `props`.
  - `lib/ledger/domain/repository/budget_settings_repository.dart` and `lib/ledger/data/repository/budget_settings_repository_impl.dart`: read the key with `CalendarDate.parse`. A bad value is `InvalidDataFailure`.
  - `test/helpers/fakes/fake_budget_settings_repository.dart`.
  - `lib/shortcuts/domain/projection/projected_book.dart`: `_ProjectedSettings.pinCarryStart` throws `_readOnly`.
  - `lib/home/presentation/bloc/home_bloc.dart`, `lib/ledger/di/ledger_module.dart`, `lib/ledger/ledger.dart`, and the Home DI and route that build `HomeBloc`.
- Create: `lib/ledger/domain/carry_start.dart`, `lib/ledger/domain/usecase/pin_carry_start.dart`
- Test: `test/ledger/domain/carry_start_test.dart`, `test/ledger/domain/usecase/pin_carry_start_test.dart`, `test/home/presentation/bloc/home_bloc_test.dart` (add a case), plus a backup round-trip case in the existing backup repository test.

**Interfaces:**
- Produces `BudgetSettingsRepository.pinCarryStart(CalendarDate start) → TaskEither<Failure, Unit>`. It writes the key.
- Produces `abstract final class CarryStart` with `static CalendarDate resolve({required Option<CalendarDate> firstLogged, required PayCycle current})`:
  - If `firstLogged` is on or before `current.start`, return `current.start`. This is the upgrader whose current cycle is fully tracked, the D39 rule.
  - Otherwise, including `none`, return `current.end.addDays(1)`. This covers a fresh install and anyone whose first entry was saved this cycle.
- Produces `final class PinCarryStart implements UseCase<Unit, PayCycle>`. If `settings.carryStart` is set, it does nothing. Otherwise it reads `firstLoggedOn()`, resolves and writes. It never overwrites.
- `HomeBloc._onLoadRequested`: after `_getCycleSummary` succeeds, it runs `_pinCarryStart(summary.cycle)`. A failure there is logged with `AppLogger.recordError` and does not block Home. It must never pin before a summary exists.

- [ ] **Step 1: Write the failing tests:**
  - `resolve: first entry saved before the cycle start gives the cycle start`: first logged 20 Aug, cycle 4 Sep to 3 Oct, result 4 Sep.
  - `resolve: first entry saved on the start day gives the cycle start`.
  - `resolve: first entry saved mid-cycle gives the next payday`: first logged 10 Sep, result 4 Oct.
  - `resolve: no entries gives the next payday`.
  - `PinCarryStart writes once and never overwrites`: run it twice with different cycles, and the stored value stays the first one.
  - `HomeBloc pins the carry start after a successful load, and not after a failed one`.
  - `backup without carry_start restores with it unset; with it, keeps it` (Review Focus 5).
  - Review Focus 1, `an upgrader with past old-money fixes sees the same hero before and after the pin`: build a ledger with a *Not logged* *Got* of ₹9,000 in August and run `GetCycleSummary` on 15 Sep. Then run `PinCarryStart` and `GetCycleSummary` again. `todayShare` is equal both times.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement the code described under Interfaces, and register `PinCarryStart` in `ledger_module.dart`.
- [ ] **Step 4:** Run the tests, then `flutter analyze`. Expected: PASS and clean.
- [ ] **Step 5: Commit:** `Carry start: resolved by D39, pinned on Home's load (BR-26, D238)`.

### Task 4: `CF` in the pool (`GetCycleSummary`, `SafeToSpend`, `CycleSummary`)

**Files:**
- Modify:
  - `lib/ledger/domain/entities/cycle_inputs.dart`: add `final Money carriedIn` (default `Money.zero`) with dartdoc "`CF`: the balance carried in from earlier cycles (BR-26)", and add it to `props`.
  - `lib/ledger/domain/safe_to_spend.dart`: `_pool` adds `inputs.carriedIn`.
  - `lib/ledger/domain/entities/cycle_summary.dart`: add `final Money carriedIn`, passed through by `SafeToSpend.compute`.
  - `lib/ledger/domain/usecase/get_cycle_summary.dart`: `_summarise` reads `CF`. If `settings.carryStart` is `none`, or `start ≥ cycle.start`, `CF` is `Money.zero`. Otherwise it is `_ledger.balanceBetween(start, cycle.start)`. `_DayTotals` holds `carriedIn`, so `_asItStood` (yesterday and the week bars) uses the same `CF`.
- Test: `test/ledger/domain/safe_to_spend_test.dart`, `test/ledger/domain/usecase/get_cycle_summary_test.dart`, `test/ledger/domain/fix_my_number_test.dart`

**Interfaces:**
- Consumes: `balanceBetween` (Task 2) and `BudgetSettings.carryStart` (Task 3).
- Produces: `CycleSummary.carriedIn: Money`, read by Tasks 6 and 7. `FixMyNumber.held` needs no change: `remaining` already includes `CF`.

- [ ] **Step 1: Write the failing tests:**
  - `SafeToSpend: carriedIn raises the pool`: same inputs with `carriedIn` ₹4,400, `D = 31`. `pool` is 4,400 higher and `todayShare` rises by `floor` steps, either 141 or 142. Assert the exact value from the fixture.
  - `SafeToSpend: negative carriedIn larger than the pool is Over for the cycle with Over by including it` (Review Focus 4). Use `I = 45,000`, no other spending and `carriedIn = −50,000`, so the state is `OverForCycle` and the amount over is ₹5,000.
  - `GetCycleSummary: the design's worked example`:
    - carry start 4 Sep;
    - September has Got 45,000, typed Spent 39,600 and Saved 1,000;
    - today is 4 Oct, the cycle is 4 Oct to 3 Nov, and October has salary 45,000.
    - Assert `carriedIn == ₹4,400`.
    - Then add a 3,100-short September variant and assert `carriedIn == −₹3,100`.
    - Then a running-on case: today is 4 Nov and October ended ₹2,000 short, so `carriedIn == ₹2,400`.
  - `GetCycleSummary: carry start unset gives carriedIn zero`.
  - `GetCycleSummary: carry start inside the current cycle gives zero`.
  - `GetCycleSummary: a back-dated Spent into the previous cycle lowers today's share at once` (Review Focus 2, E6).
  - `GetCycleSummary: payday change bridge keeps CF; changing back restores it` (Review Focus 3). Add a `PaySwitch` on 26 Oct as in BR-1a's example, assert `carriedIn` is unchanged, then switch back and assert it is the same.
  - `GetCycleSummary: yesterday's note and week bars use the same carriedIn`. With `carriedIn` ₹3,100, yesterday's `A` includes it, so the saved-yesterday `X` is unchanged by the carry.
  - `FixMyNumber.held includes carriedIn`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement the changes listed under Files.
- [ ] **Step 4:** Run the whole suite with `flutter test`. Existing tests must pass unchanged, because `carriedIn` defaults to zero. If one fails, stop and report it; don't edit it.
- [ ] **Step 5: Commit:** `Carry forward in the pool (BR-3, BR-26)`.

### Task 5: The widget's projection carries too

**Files:**
- Modify:
  - `lib/shortcuts/domain/usecase/project_widget_days.dart`: `_copy` also reads `balanceBetween(carryStart, from)` when the carry start is set and earlier than `from`, and passes it as `carryBaseline`.
  - `lib/shortcuts/domain/projection/projected_book.dart`: add a constructor parameter `Money carryBaseline = Money.zero`. `_ProjectedLedger.balanceBetween(from, before)` returns `carryBaseline` plus the same counting over the book's entries (copied and posted) and paybacks dated in `[max(from, windowStart), before)`, where `windowStart` is the copy's `from`. Replace Task 2's temporary stub.
- Test: `test/shortcuts/domain/usecase/project_widget_days_test.dart`

**Interfaces:**
- Consumes: `balanceBetween` and `BudgetSettings.carryStart`.

- [ ] **Step 1: Write the failing tests:**
  - `projected rows equal Home's summary on every day, with a carry`: seed a carry start two cycles back. Today's row's share equals `GetCycleSummary`'s.
  - `the first row after payday carries this cycle's unspent money`: nothing typed after today, so next payday's `carriedIn` equals today's `remaining + B + R` minus the bills and savings posted before payday. That is the end-of-cycle `H` with no more spending. Assert it through the row's share.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement the changes listed under Files.
- [ ] **Step 4:** Run `flutter test test/shortcuts`. Expected: PASS.
- [ ] **Step 5: Commit:** `Widget projection carries the balance (FR-WG-5, BR-26)`.

### Task 6: *Can I afford it?* counts the likely carry

**Files:**
- Modify:
  - `lib/ledger/domain/safe_to_spend.dart`: add `static Option<Money> expectedLeftover(ForecastInputs inputs)`. It is `none` when `elapsed < 3`, the same gate as `TooEarlyToForecast`. Otherwise it is `floorDiv(remaining × elapsed − V_prev × (D − 1), elapsed)` in paise, unrounded and possibly negative. Expose it on `CycleSummary` as `final Option<Money> expectedLeftover`, set in `compute`.
  - `lib/spends/domain/entities/afford_context.dart`: add `final Money carryNext`.
  - `lib/spends/domain/usecase/get_afford_inputs.dart`: inject `GetCycleSummary` and set `carryNext = summary.expectedLeftover.getOrElse(() => Money.zero)`.
  - `lib/spends/di/spends_module.dart`.
  - `lib/spends/domain/affordability.dart`: `AffordInputs` gets `required Money carryNext`.
  - `lib/spends/presentation/bloc/afford_bloc.dart`: pass it.
- Test: `test/spends/domain/affordability_test.dart`, `test/spends/domain/usecase/get_afford_inputs_test.dart`, `test/ledger/domain/safe_to_spend_test.dart`

**Interfaces:**
- `Affordability.answer` keeps its signature. The rule is the design's:
  - `carry⁺ = max(0, carryNext)` and `carry⁻ = min(0, carryNext)`.
  - `need = max(0, price − have − carry⁺)`. It is used by *Yes, you can*, by `n` and by the result's `need`. *Start saving*'s `T` stays `need` (or `need + S`), as today.
  - `spare = max(0, roundDown500(room − floor × days))` is unchanged and drives *Not yet* and `savingPerDay`.
  - `spareCard = max(0, roundDown500(room + carry⁻ − floor × days))`. *Yes, without a loan* tests `need ≤ spareCard`, and `cardPerDay = floor((room + carry⁻ − need) / days)`.
  - The history gate is unchanged. With no history, `need` still subtracts `carry⁺`.

- [ ] **Step 1: Write the failing tests**, using the BR-24 worked example: `room` 32,000, `usual` 750, `days` 30.
  - `carryNext zero leaves every BR-24 example unchanged`: the existing cases must pass with `carryNext: Money.zero`.
  - `positive carry cuts need`: price 1,27,000, have 60,000, carryNext 4,400. `need` is 62,600 and the answer is *Not yet*, with `spare` 5,000 and `n = ceil(62,600 / 5,000) = 13`. Without the carry, `n` is 14.
  - `positive carry can reach Yes, you can`: price 64,400, have 60,000, carryNext 4,400. `need = 0`, so *Yes, you can*.
  - `negative carry shrinks only the card path`: price 1,00,000, have 95,000, carryNext −1,000. `need` is 5,000 and `spareCard = roundDown500(32,000 − 1,000 − 27,000) = 4,000`, so the answer is *Not yet*. `spare` stays 5,000, so the monthly put-in is 5,000.
  - `negative carry, card day amount`: price 1,00,000, have 97,000, carryNext −1,000. `need` is 3,000, `need ≤ 4,000`, so *Yes, without a loan* with `cardPerDay = floor((32,000 − 1,000 − 3,000) / 30) = ₹933`.
  - `expectedLeftover is none before 3 days, and unrounded after`: remaining 10,000, elapsed 5, `V_prev` 2,000, `D` 10. Then `(10,000 × 5 − 2,000 × 9) / 5 = 6,400`.
  - `GetAffordInputs reads carryNext from the summary`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement the changes listed under Files.
- [ ] **Step 4:** Run `flutter test test/spends test/ledger`. Expected: PASS.
- [ ] **Step 5: Commit:** `Can I afford it counts the likely carry (BR-24, BR-26)`.

### Task 7: Copy, the Spends line and the Ask AI context

**Files:**
- Modify:
  - `lib/l10n/app_en.arb`:
    - reword the existing keys `fixTitle`, `fixHelper`, `fixGuardQuestion`, `fixGuardNo`, `fixNoticeCountOnly`, `overCycleCard`, `overCycleCardMonthEnd`, `overCycleCardWeek` and `affordHaveHint`;
    - add `spendsCarriedIn` ("{amount} from {cycle}") and `spendsCarriedShort` ("{amount} short from {cycle}"), each with `@` descriptions citing BR-26.
  - `lib/spends/domain/entities/spends_overview.dart`: add `final Money carriedIn`.
  - `lib/spends/domain/usecase/get_spends_overview.dart`: same rule as Task 4, for the viewed cycle.
  - `lib/spends/presentation/widgets/spends_split_card.dart`: one line under the card's answer, hidden when `carriedIn` is zero, naming `previous` through `CycleLabel`.
  - `lib/spends/presentation/pages/spends_page.dart`.
  - `lib/ask_ai/domain/prompt_builder.dart`: `_context` appends `, carried in {±amount} from earlier periods` when the summary's `carriedIn` is not zero.
- Test:
  - `test/spends/domain/usecase/get_spends_overview_test.dart`;
  - `test/spends/presentation/widgets/spends_split_card_test.dart` (line shown and hidden; TalkBack reads the spoken amount; at the `TestWindows` sizes; at 1.5× and 2× text);
  - `test/ask_ai/domain/prompt_builder_test.dart`;
  - the existing Fix sheet and over-card widget tests, where they assert on the copy. Only the expected strings change, and only because Task 1's SPEC changed them.

**Copy:**
- **Working copy:** run the `design-content` agent on these keys with the design doc first. It returns the final strings. The working drafts are:
  - `fixTitle`: "How much money do you have left?"
  - `fixHelper`: "Bank and cash together. Leave out money you keep aside."
  - `fixGuardQuestion`: "That's {gap} more. Is all of it money you can spend?"
  - `fixGuardNo`: "No, some is kept aside"
  - `fixNoticeCountOnly`: "Count only money you can spend."
  - the over cards: drop "It starts again on payday"; "This month's money is used up. Payday is {date}."
  - `affordHaveHint`: "Money you've put away for this, outside hisaab"
- **Unused placeholders:** if a reworded key no longer uses `{period}`, remove the placeholder and update its callers.

- [ ] **Step 1:** Get the copy from `design-content` and write it into the ARB. Run `flutter gen-l10n`.
- [ ] **Step 2: Write the failing tests:**
  - `Spends shows "₹4,400 from September" for October`.
  - `Spends shows "₹3,100 short from September"`.
  - `the line is hidden when nothing carried`.
  - `prompt context states the carry`.
  - `prompt context omits it at zero`.
- [ ] **Step 3:** Run them. Expected: FAIL.
- [ ] **Step 4:** Implement the changes listed under Files.
- [ ] **Step 5:** Run `flutter test`, `flutter analyze` and `scripts/changed_lines_coverage.sh main`. Expected: all pass, coverage at least 90%. List any uncovered line with a reason.
- [ ] **Step 6: Commit:** `Carry forward on Spends, Ask AI and the Fix sheet copy (BR-26, FR-FX-2)`.

### Task 8: Feature doc and device check

**Files:**
- Modify: `docs/features/fix-my-number/` (the guard file), plus the matching `docs/features/` file for the widget projection and the afford check, where they describe behaviour changed above.

- [ ] **Step 1:** Update the feature docs named under Files.
- [ ] **Step 2:** Device check with the `live-app-inspection` skill:
  - Upgrade-install over a build without carry. The hero is unchanged and `carry_start` is set.
  - Set the clock past payday. The hero includes last cycle's leftover, Spends shows the line, and the widget's row matches Home.
- [ ] **Step 3: Commit:** `docs: carry forward in feature docs`.
