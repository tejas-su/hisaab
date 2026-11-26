# More Categories Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Allow up to 12 *Spent* categories of the user's own. The tray grid stays at 12 tiles: from the 5th own category on, slot 12 becomes a *More* tile that opens the extras.

**Architecture:** The cap lives in `OwnCategories` (ledger domain) and both use cases read it. The tray works out which own categories go on the grid and which go in *More* from `EntryForm.tiles` using getters. There is no new data and no migration. *More* is a new `AddEntryStep` drawn with the same `CategoryTile`s, so a tap there saves exactly as a grid tap does.

**Tech Stack:** Flutter 3.47, flutter_bloc (sealed events), fpdart, sqflite_common_ffi in tests, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-11-26-more-categories-design.md` (amends D138, FR-AD-9, FR-SE-2).

## Global Constraints

- Cap: `OwnCategories.max = 12` own categories shown (hidden ones don't count). Grid slots for own: `OwnCategories.gridSlots = 4`.
- The 8 built-in tiles and own #1–3 never move. Own #4 leaves slot 12 only when a 5th own category exists.
- Strings only in `lib/l10n/app_en.arb` (run `flutter gen-l10n`). Banned words: "transaction", "debit/credit", "budget period", "Oops". Final copy passes `design-content`.
- Icons through `AppIcon`/`AppIcons` (Hugeicons), always labelled. No marigold on *More*, *New* or the link. Colours from `context.colors` only.
- Import `package:material_ui/material_ui.dart`, never `flutter/material.dart`.
- Coverage ≥ 90% of changed lines (`scripts/changed_lines_coverage.sh main`); `flutter analyze` clean.
- **Existing tests that pin the old cap of 4 are updated here on purpose**, because the owner approved superseding D138's cap (Task 1, Task 5). No other existing test may change.

## Review Focus

1. **Hiding drops the count back to 4:** with 5 own, hiding one of them leaves 4, and slot 12 is own #4's tile again with no *More*. Test: Task 2 `moreTiles` and `gridTiles` after hiding.
2. **Editing an entry that's in an extra category:** in edit mode with 5 or more own, *More* is there, and picking an extra moves the entry. Test: Task 4 tray test.
3. ***Got* kind:** no *More*, no link, no *New*, whatever the own count. Test: Task 2.
4. **320dp at 2× text:** the *More* step with 9 extras plus *New* scrolls and never clips. Test: Task 4 at `TestWindows`.
5. **A name typed from *More*'s *New* that matches a grid category:** it saves there (E43) and makes no 13th. Test: Task 4 tray test.

---

### Task 1: Raise the cap to 12

**Files:**
- Modify: `lib/ledger/domain/entities/category.dart:86-93` (`OwnCategories`)
- Modify: `lib/ledger/domain/failures/ledger_failures.dart:49-51`, the doc comments in `lib/ledger/domain/usecase/add_own_category.dart:40` and `lib/ledger/domain/usecase/set_category_hidden.dart:27-28` ("4" → "`OwnCategories.max`")
- Test: `test/ledger/domain/usecase/add_own_category_test.dart:68-95`, `test/ledger/domain/usecase/edit_category_test.dart:90-97`

**Interfaces:**
- Produces: `OwnCategories.max == 12`, `OwnCategories.gridSlots == 4` (`static const int`, documented "Own categories that fit on the tray grid; from one more, slot 12 is *More*").

- [ ] **Step 1: Update the cap tests.** Add a test helper `List<String> names(int n)` that returns `n` distinct valid names (`'Own 1'`…). Rename and rewrite:
  - `'a thirteenth shown category is refused'`: add 12, then `add('Salon')` → `OwnCategoryLimitFailure`, `own()` has length 12.
  - `'a fifth shown category is allowed'`: add 4, then `add('Salon')` is `Right`, `own()` has length 5.
  - `'a hidden category does not count toward the 12'` and `'bringing back a hidden category is refused when 12 are already shown'`: the same tests as before with 12.
  - `edit_category_test`: `'bringing one back is refused when 12 are already shown'`.
- [ ] **Step 2:** Run `flutter test test/ledger/domain/usecase/add_own_category_test.dart test/ledger/domain/usecase/edit_category_test.dart`. Expected: the fifth-allowed test fails and the 12-cap tests fail.
- [ ] **Step 3:** Set `max = 12`, add `gridSlots = 4`, and change the failure message to `'${OwnCategories.max} of your own is the most'`.
- [ ] **Step 4:** Run the same command. Expected: all pass.
- [ ] **Step 5:** Commit `feat(ledger): allow 12 own categories (supersedes D138 cap)`.

### Task 2: Work out the grid and *More* from the form

**Files:**
- Modify: `lib/add_entry/presentation/bloc/add_entry_state.dart` (enum + `EntryForm` getters)
- Modify: `lib/add_entry/presentation/bloc/add_entry_event.dart`, `lib/add_entry/presentation/bloc/add_entry_bloc.dart:65-118`
- Test: `test/add_entry/presentation/bloc/add_entry_state_test.dart`, `test/add_entry/presentation/bloc/add_entry_bloc_test.dart`

**Interfaces:**
- Consumes: `OwnCategories.max`, `OwnCategories.gridSlots`.
- Produces:
  - `AddEntryStep.more` (doc: "The user's own categories past the grid, from the *More* tile").
  - `EntryForm.gridTiles → List<Category>`: all `tiles` when own ≤ `gridSlots`; otherwise the built-in ones plus the first `gridSlots − 1` own ones.
  - `EntryForm.moreTiles → List<Category>`: own ones from index `gridSlots − 1` when own > `gridSlots`, else empty.
  - `EntryForm.canAddOwn` keeps its meaning, *the dashed New tile is on the grid*: *Spent* and own < `gridSlots`. Its existing tests stay unchanged.
  - `EntryForm.showsNewLink → bool`: *Spent* and own == `gridSlots`.
  - `EntryForm.canAddMore → bool`: *Spent* and `gridSlots` < own < `max` (the *New* tile in the *More* step).
  - `final class AddEntryMoreOpened extends AddEntryEvent` (doc: "The user tapped the *More* tile").
  - Bloc: `AddEntryMoreOpened` → `step: AddEntryStep.more`. Back from `more` goes to `category`, and back from `newName` still goes to `category`.

- [ ] **Step 1: Failing state tests** (build forms with `seedCategories` plus n own; a helper `own(int n)`):
  - With 4 own: `gridTiles` = all 12, `moreTiles` empty, `showsNewLink` true, `canAddOwn` false, `canAddMore` false.
  - With 5 own: `gridTiles` = 8 built-in + own #1–3 (ids in order), `moreTiles` = own #4–5, `showsNewLink` false, `canAddMore` true.
  - With 12 own: `moreTiles` length 9, `canAddMore` false.
  - With 3 own: `canAddOwn` true, `showsNewLink` false, `moreTiles` empty.
  - *Got* with 6 own present in categories: `moreTiles` empty, `showsNewLink`, `canAddMore` and `canAddOwn` all false.
  - Hiding: 5 own, one hidden (filtered by the bloc's `_tilesFor`) → bloc built with them gives `moreTiles` empty and `gridTiles` length 12.
- [ ] **Step 2: Failing bloc tests:** `AddEntryMoreOpened` from `category` → `step == AddEntryStep.more`. `AddEntryBackPressed` from `more` → `category` with `rupees` kept.
- [ ] **Step 3:** Run `flutter test test/add_entry/presentation/bloc/`. Expected: FAIL (the getters and the event don't exist).
- [ ] **Step 4:** Implement the getters, the enum value, the event, the handler and the `_onBackPressed` arm.
- [ ] **Step 5:** Run the same command. Expected: PASS, the existing `canAddOwn` tests included.
- [ ] **Step 6:** Commit `feat(add_entry): grid and More tiles from the form`.

### Task 3: The grid shows *More* and the 4-exactly link

**Files:**
- Create: `lib/add_entry/presentation/widgets/more_categories_tile.dart`, `lib/add_entry/presentation/widgets/new_category_link.dart`
- Modify: `lib/add_entry/presentation/widgets/category_step.dart`, `lib/core/design/app_icons.dart`, `lib/l10n/app_en.arb`
- Test: `test/add_entry/presentation/widgets/category_step_test.dart`

**Interfaces:**
- Consumes: `gridTiles`, `moreTiles`, `canAddOwn`, `showsNewLink`, `AddEntryMoreOpened`, `AddEntryNewCategoryOpened`.
- Produces:
  - `MoreCategoriesTile({required int count, required VoidCallback? onPressed})`, key `'more-categories'`: a plain tile like `CategoryTile`, icon `AppIcons.moreCategories`, label `strings.moreCategoriesTile`, semantics `strings.moreCategoriesLabel(count)`.
  - `NewCategoryLink({required VoidCallback? onPressed})`, key `'new-category-link'`: an `ink`-text link with `AppIcons.add`, 48dp target, label `strings.newCategory`.
  - `AppIcons.moreCategories`: a Hugeicons "more horizontal" stroke-rounded glyph. Check the exact constant name in the installed `hugeicons` package. `AppIcons.more` is already taken (arrow up).
  - ARB: `moreCategoriesTile: "More"`, `moreCategoriesLabel: "More categories, {count} more"` (int), and `ownCategoriesFull` becomes `"{max} of your own is the most. Hide one in Settings to make room."` (int `max`). Update its two callers to pass `OwnCategories.max`.

- [ ] **Step 1: Failing widget tests:**
  - `'with 4 own, the grid has 12 tiles and a New category link, no More (FR-AD-9)'`.
  - `'tapping the link opens the name step'`: the bloc state `step == newName`.
  - `'with 5 own, slot 12 is More and own #4 is not on the grid'`: `find.byKey(ValueKey('tile-${own4.key}'))` finds nothing.
  - `'tapping More opens the More step'`.
  - `'More reads "More categories, 2 more"'`: semantics label.
  - `'with 3 own the dashed New tile still follows them'`: unchanged behaviour.
- [ ] **Step 2:** Run `flutter test test/add_entry/presentation/widgets/category_step_test.dart`. Expected: the new tests fail.
- [ ] **Step 3:** In `CategoryStep`, `_cells` uses `form.gridTiles`. Append a sentinel for *More* when `moreTiles.isNotEmpty`; `null` stays *New*, so use a small private sealed cell type or a second sentinel and pick one. Replace the `!form.canAddOwn` full line with `if (form.showsNewLink) NewCategoryLink(...)`. Run `flutter gen-l10n`.
- [ ] **Step 4:** Run the same command. Expected: all pass, the existing alignment tests included.
- [ ] **Step 5:** Commit `feat(add_entry): More tile and New category link on the grid`.

### Task 4: The *More* step

**Files:**
- Create: `lib/add_entry/presentation/widgets/more_categories_step.dart`
- Modify: `lib/add_entry/presentation/pages/add_entry_tray.dart:97-105` (switch arm), `lib/l10n/app_en.arb`
- Test: `test/add_entry/presentation/widgets/more_categories_step_test.dart`, `test/add_entry/presentation/pages/add_entry_tray_test.dart`

**Interfaces:**
- Consumes: `moreTiles`, `canAddMore`, `AddEntryCategoryPicked`, `AddEntryNewCategoryOpened`, `AddEntryBackPressed`, `OwnCategoriesFullLine`.
- Produces: `MoreCategoriesStep({required AddEntryState state})`. It has `TrayStepTitle` (amount, `strings.whatWasItFor`, back to the grid with `strings.backToCategories`), then a 4-column grid of `CategoryTile`s for `moreTiles` with the same key, flash and semantics as `CategoryStep._tile`, then `NewCategoryTile` when `canAddMore`, else `OwnCategoriesFullLine`. It sits in a `SingleChildScrollView` with `CategoryStep`'s padding.
  - ARB: `backToCategories: "Back to categories"`.

- [ ] **Step 1: Failing widget tests:**
  - `'lists own #4 onward, oldest first, then New'`.
  - `'tapping a tile saves into it and flashes it (FR-AD-5)'`: the state is `AddEntrySaving(categoryId: own4.id)`.
  - `'at 12 own, no New and the full line says 12'`: finds `'12 of your own is the most. Hide one in Settings to make room.'`.
  - `'fits at TestWindows sizes at 2× text'`: loop over `TestWindows` as `category_step_test` does, with no overflow exception; the last tile can be reached by scrolling.
- [ ] **Step 2: Failing tray tests (real SQLite fakes, as the existing tray tests use):**
  - `'with 5 own, More → Gym saves the entry in Gym and the tray closes'`.
  - `'editing an entry: More is shown and picking an extra moves it (FR-AD-8)'`.
  - `'More → New → "food" saves in Food and makes no category (E43)'`.
  - `'system back on More returns to the grid with the amount kept'`.
- [ ] **Step 3:** Run `flutter test test/add_entry/`. Expected: the new tests fail.
- [ ] **Step 4:** Implement the step and add `AddEntryStep.more => MoreCategoriesStep(state: state)` to `_step`. Run `flutter gen-l10n`.
- [ ] **Step 5:** Run `flutter test test/add_entry/`. Expected: PASS.
- [ ] **Step 6:** Commit `feat(add_entry): More step for own categories past the grid`.

### Task 5: Settings counts to 12

**Files:**
- Modify: nothing in `lib/settings/presentation/pages/categories_page.dart`, which already reads `OwnCategories.max`. Check that `category_name_question.dart:145` passes `OwnCategories.max` (done in Task 3).
- Test: `test/settings/presentation/pages/categories_page_test.dart:56,118,153-155,209-224`, `test/settings/presentation/bloc/categories_bloc_test.dart:60-66`

- [ ] **Step 1: Update the cap tests:** "0 of 4" → "0 of 12", and so on. `'with 12 of the user\'s own, Add a category is gone'` shows "12 of 12". Add `'with 5 of the user\'s own, Add a category is still there'`. In the bloc test, `'adding a thirteenth is refused as full'`.
- [ ] **Step 2:** Run `flutter test test/settings/`. Expected: PASS, since the code already follows the constant. If one fails, fix the code, not the test.
- [ ] **Step 3:** Commit `test(settings): categories page counts to 12`.

### Task 6: Docs and final checks

**Files:**
- Modify: `docs/SPEC.md` (the glossary row at line 67; BR-11 at line 268: "up to **12**, the first 3 on the grid, the rest under *More* once there are 5"; FR-AD-9 AC-1 for the link at 4 and *More* from 5; a new AC for the *More* step; FR-SE-2 AC-1 "2 of 12"; E45 with the swap back; new edge cases for hiding back to 4 and for *More* in edit mode)
- Modify: `docs/UI_DESIGN.md:366` (tray grid) and `:500` ("2 of 12")
- Modify: `docs/DECISIONS.md`: append **D225** (2026-11-26): *Up to 12 own categories; from the 5th, slot 12 is More* (supersedes D138's cap of 4; rejected: a choose-3 setting, a 4th grid row, a name inside Other, swap a slot)
- Modify: `docs/design/mockups/33-own-categories.html`: a short note that D225 changes the full state (no new mockup)

- [ ] **Step 1:** Make the doc edits above. Every new AC cites the test names from Tasks 2–5.
- [ ] **Step 2:** Run `flutter analyze`. Expected: `No issues found!`
- [ ] **Step 3:** Run `flutter test`. Expected: all pass.
- [ ] **Step 4:** Run `scripts/changed_lines_coverage.sh main`. Expected: ≥ 90%; list any uncovered line with a reason.
- [ ] **Step 5:** Ask `design-content` to review the 4 new or changed ARB strings, and apply what it changes.
- [ ] **Step 6:** Commit `docs: D225 more own categories`.
