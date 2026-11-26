# More Catalogue Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the *More* step the whole catalogue: a quiet name box, then *Your own*, then the ready-made words. One tap saves, creating the category on first use.

**Architecture:** The ready-made word list lives in the ledger domain. The sheet's contents for a typed name come from one pure builder in `lib/add_entry/domain/`. The bloc reuses the existing find-or-make-and-save path (`AddOwnCategory` + `SaveEntry`), and `AddEntryFinished` reports a category it made, so the Home route can offer Undo.

**Tech Stack:** Flutter 3.47, flutter_bloc, fpdart, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-11-26-more-categories-design.md` (Revision 2), mockup `docs/design/mockups/55-more-categories-options.html`.

## Global Constraints

- The grid is unchanged: slot 12 is *More* from 4 own; the cap stays `OwnCategories.max = 12`.
- Strings only in `lib/l10n/app_en.arb`; Hugeicons via `AppIcons`; colours via `context.colors`; marigold only on the *Save in "…"* well (the step's act).
- No confirmation dialogs; Undo only when a tap made (or brought back) a category.
- Coverage ≥ 90% of changed lines; `flutter analyze` clean.

## Review Focus

1. **A typed name equal to a built-in** ("food", "FOOD"): Food shows and there is no *Save in*. Test: Task 2.
2. **A ready-made word that is already a hidden own category:** a tap brings it back (no copy), and Undo hides it again. Test: Tasks 3 and 5.
3. **At 12 own:** no box, no words; *Your own* still saves. Test: Task 2 and Task 4.
4. **Overlap word typed** ("Cab"): the Travel well with its note, and no *Save in "Cab"*. Test: Task 2.
5. **Icon *Change* from the More sheet returns to the More sheet, not the name step.** Test: Task 3.

---

### Task 1: Ready-made words

**Files:** Create `lib/ledger/domain/ready_made_categories.dart` (exported from `ledger.dart`); Test `test/ledger/domain/ready_made_categories_test.dart`.

**Produces:** `abstract final class ReadyMadeCategories { static const Map<String, String> overlaps; static List<(String, List<String>)> get groups; }`
- `overlaps`: icon key → built-in category key, as listed in the spec's Revision 2.
- `groups`: `CategoryIconGroups.all` with each list minus `overlaps.keys` and `tag`; empty groups dropped.

**Note:** `CategoryIconGroups` lives in `lib/ledger/presentation/`. The domain must not import presentation, so the group order is mirrored as data in the domain file, and a test asserts that the two lists agree.

- [ ] Test (fails): `groups` holds `groceries`, `chai`, `gym`; holds no `cab`, `eating_out` or `tag`; every key in `overlaps` is in `CategoryIcon.keys`; every remaining key appears in `CategoryIconGroups.all` in the same order.
- [ ] Implement, run `flutter test test/ledger/domain/ready_made_categories_test.dart` → PASS, then commit.

### Task 2: What the More sheet shows

**Files:** Create `lib/add_entry/domain/more_sheet.dart`; Test `test/add_entry/domain/more_sheet_test.dart`.

**Produces:**
- `sealed class MoreWell`, with three cases:
  - `MoreCategoryChoice(Category category, {String? via})`. `via` is the typed overlap word for the "Cab is in Travel" note.
  - `MoreWordChoice(String iconKey, String word)`.
  - `MoreSaveTyped(String name)`.
- `final class MoreSheetContent { final bool full; final List<Category> yours; final List<(String group, List<MoreWordChoice>)> words; final List<MoreWell> results; }`
- `static MoreSheetContent MoreSheet.build({required String query, required List<Category> shown, required List<Category> extras, required String Function(Category) labelOf, required String Function(String iconKey) wordOf})`

**Rules:**
- With an empty trimmed query:
  - `yours = extras`.
  - `words` = the ready-made groups minus any word whose name equals (ignoring case) a label in `shown`.
  - `results` is empty.
- With a query:
  - `results` = categories in `shown` whose label contains the query (ignoring case), in their order.
  - Then, for each overlap word containing the query, its built-in as `MoreCategoryChoice(via: word)`, unless that built-in is already listed.
  - Then the ready-made words containing the query, minus those already shown as categories.
  - Then `MoreSaveTyped(query.trim())`, unless some label or word equals the query (ignoring case).
- `full` is true when the own count in `shown` is at least `OwnCategories.max`. When full, `words` is empty and the query is ignored.

- [ ] Tests (fail first):
  - Empty query: the right sections, and Gym is left out of the words when the user already has Gym.
  - "ch" → Chai (word) plus `MoreSaveTyped('ch')`.
  - "chai" → Chai only, with no save well.
  - "food" or "FOOD" → the Food category only.
  - "cab" → Travel with `via: 'Cab'`, and no save well.
  - "Petrol" when Petrol is own #1 → the Petrol category.
  - Full at 12 → `full`, with `words` empty.
  - Whitespace-only query → same as empty.
- [ ] Implement, run the test → PASS, then commit.

### Task 3: Bloc — a word tap saves, icon step returns, made category is reported

**Files:** Modify `add_entry_state.dart`, `add_entry_event.dart` and `add_entry_bloc.dart`; Test `add_entry_bloc_test.dart`.

**Produces:**
- `AddEntryReadyMadePicked({required String iconKey, required String word, required Map<int, String> labels})`. It saves through `_addOwnCategory(NewCategory(name: word, iconKey: iconKey, labels))`, then `_saveEntry`, exactly as `_onNewCategorySaved` does (`droppable()`).
- `EntryForm.iconFrom` (`AddEntryStep`, default `newName`). `AddEntryIconStepOpened` sets it to the current step. `AddEntryIconPicked` and Back from `newIcon` return to `iconFrom`.
- `AddEntryFinished.made` (`Option<Category>`). It is `Some` when the saved category was not shown when the tray opened (new, or a hidden one brought back). It is set by both the word path and the typed-name path.

- [ ] Tests (fail first):
  - A word tap with 4 own saves the entry in a new "Chai" category with icon `chai`, and `made` is Chai.
  - Tapping a word for an own category that is already hidden: `made` is `Some` and no copy is created.
  - A typed name ("Chai stall") via `AddEntryNewCategorySaved` from `more` also reports `made`.
  - A grid tile pick has `made` = none.
  - Icon step opened from `more`: picking an icon returns to `more`, and Back from it returns to `more`.
  - A double word tap saves once (droppable): gate the fake as the existing droppable tests do.
- [ ] Implement, run `flutter test test/add_entry/presentation/bloc/` → PASS, then commit.

### Task 4: The More sheet UI

**Files:** Rewrite `lib/add_entry/presentation/widgets/more_categories_step.dart`. Create `lib/add_entry/presentation/widgets/more_name_box.dart`, a stateful `TextField` that disposes its controller. Modify `lib/l10n/app_en.arb`. Test `more_categories_step_test.dart`, whose tests from this session are rewritten.

**ARB:**
- `moreNameHint`: "Type a name"
- `moreNameLabel`: "Type a name to find or make a category" (TalkBack)
- `wordIsInCategory`: "{word} is in {category}"
- `savedInCategory`: "Saved in {name}"

**Layout:**
- `TrayStepTitle` with back = `backToCategories`.
- `MoreNameBox` (key `more-name`): typing sends `AddEntryNewCategoryNameChanged`. Not autofocused.
- With an empty query:
  - "Your own" heading, then wells, when `yours` is not empty.
  - Each word group under `strings.categoryIconGroup(group)`, as `MoreCategoryWell`s.
  - Keys: `tile-<category.key>` for categories, `word-<iconKey>` for words.
- With a query:
  - The results as wells; a `via` choice shows the `wordIsInCategory` line under the wells.
  - `MoreSaveTyped`: a wide marigold well, key `save-typed`, reading `saveInCategory(name)`. Under it, the existing `NewCategoryIconLine` (*Change* → `AddEntryIconStepOpened`).
- When `full`: no box and no words, but the *Your own* wells plus `OwnCategoriesFullLine`.
- The failed line stays; the flash stays.

- [ ] Widget tests (fail first):
  - Sections and headings at 5 own.
  - A word tap → the bloc gets `AddEntryReadyMadePicked`, and the state is `AddEntrySaving`.
  - Typing "ch" shows `word-chai` and `save-typed`.
  - "cab" shows `tile-travel` and "Cab is in Travel".
  - At 12, `more-name` is gone.
  - 320dp at 2× text scrolls with no overflow.
  - Tray end to end: More → `word-chai` → saved in a new Chai category, and the tray closes.
  - Tray: More → type "Chai stall" → `save-typed` → saved.
- [ ] Implement; run `flutter gen-l10n` and `flutter test test/add_entry/` → PASS, then commit.

### Task 5: Undo after a tap that made a category

**Files:** Modify `lib/app/routes.dart` (`openAddTray`); Test `test/app/routes_more_undo_test.dart`. Follow the existing `routes_*_test.dart` setup.

**Behaviour:** when `bloc.state` is `AddEntryFinished(made: Some(category), added: Some(entry))`, show `HisaabSnackbar(message: savedInCategory(label), action: Undo)`. Undo runs `DeleteEntry(entry.id)`, then `SetCategoryHidden(CategoryVisibility(id, hidden: true))`. Set `added` in `_finishOrFail` for both the word path and the typed path.

- [ ] Tests (fail first):
  - After a word tap: "Saved in Chai" shows; Undo leaves no Chai entry, and Chai is hidden.
  - A plain tile save shows no snackbar.
- [ ] Implement, run the test → PASS, then commit.

### Task 6: Docs and checks

- [ ] SPEC: rewrite FR-AD-9 AC-8 to Revision 2; add to BR-11 the ready-made words and the overlap rule; add edge cases (typed built-in name, hidden word brought back, Undo hides it).
- [ ] UI_DESIGN: update the More sheet sentence.
- [ ] DECISIONS: add **D226** (More is the catalogue with a name box; overlaps hidden; Groceries kept; Undo only for a made category).
- [ ] Run `flutter analyze` → clean; `flutter test` → all pass; `scripts/changed_lines_coverage.sh main` → ≥ 90%.
- [ ] Commit: `docs: D226 More catalogue`.
