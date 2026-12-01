# Entry guard: point out a likely typo or double save, right after it's made

**Status:** draft for owner approval (2026-11-27). Source: case study 41 §2A. Planned IDs: BR-26, D233, edge-case rows after E185.

## Why
A typo such as ₹2,000 for ₹200 silently ruins today's number, and nothing in hisaab catches it (case study 33, G1: "the number goes wrong silently"). The guard points it out while *Undo* is still on screen.

## Goals, non-goals, anti-goals
- **Goals:** catch an amount that's far above what this category usually costs, and catch the same entry saved twice. Both are said in the notice that already follows the save.
- **Non-goals:** amounts that are too *low* (₹20 for ₹200). Those make the number cautious, not wrong in a harmful way, and small amounts vary for real. Also out: edits, *Got*, fixes, savings, bills posted by the engine, and split changes.
- **Anti-goals:** a dialog, a new tap, or anything that moves on the Add path (CLAUDE.md entry speed, D4: Undo, not confirmations). Words that judge the spend (D9: no shame moment). Anything stored or logged about it (NFR-3).

## Approaches (owner picked A, 2026-11-27)
- **A. Ten times the category's typical spend (picked).** It works for every category once there's a little history.
- B. Ten times the habit's usual amount. Rejected: BR-17 rule 4 only gives an amount for regular habits (Chai ₹20), so most categories would never be checked.
- C. A share of income (like the Fix guard, `I ÷ 10`). Rejected: it flags real big purchases and misses ₹2,000 for ₹200 chai.

## The rule (BR-26 draft)
1. **When:** after the Add tray saves a new *Spent* entry. That is the same trigger as FR-PO-1's saved notice: a tile tap, *Save in {name}*, or the *your usual* pill.
2. **Typical amount:** the median of the **paid** amounts (what was typed, D227) of the 20 *Spent* entries in that category saved most recently (by `created_at`, newest first; one read then also serves rule 4, and a backdated double still shows). It leaves out the new entry and engine-posted bill entries (`recurring_id` set). It needs **at least 5** entries, otherwise there's no check. With an even count, take the lower middle value, so the integer paise result is the same on every run.
3. **Unusual:** `paid_new ≥ 10 × typical`.
4. **Double:** another *Spent* entry in the same category with the same paid amount, created at most **120 s** before the new one.
5. **Both true:** say *double*, because it's the more specific claim.
6. **The words** sit in the saved notice after "Saved ₹2,000 to Chai", on a second line (draft copy, for `design-content` to review):
   - Unusual: "Usually about ₹20"
   - Double: "Same as one a moment ago"
   - Each gets a spoken twin with amounts in words, as FR-PO-1 does.
7. **Actions are unchanged:** *Split* and *Undo* (FR-PO-1). No new control.

## Sketch
```
┌────────────────────────────────────────────┐
│ Saved ₹2,000 to Chai          Split   Undo │
│ Usually about ₹20                          │
└────────────────────────────────────────────┘
```

## My calls (check these)
- **10× and 5 entries:** 10× catches one extra zero. 5 entries is about a week of daily use. Both are constants in one rules class, like `HabitRules`.
- **Median, not average,** so one big real spend doesn't raise the typical amount.
- **Paid, not your part,** because the guard checks what was typed (D227).
- **The notice with a guard line stays 6 s instead of 4 s,** so there's time to read two lines. With TalkBack it still stays until dismissed (D105).
- **Where the code lives:** a pure `EntryGuard` in `lib/add_entry/domain/`, written test-first, fed by one ledger query (the last 20 typed *Spent* in a category, plus entries from the last 120 s). `SavedNotice` (M13 Task 14) passes in the result. The builder settles the exact repository method.
- **Order:** build this after M13 Task 14, on its own branch, so it doesn't mix with M13's work in progress.

## Docs in the same change
SPEC: BR-26, an FR-PO-1 note, edge-case rows (fewer than 5 entries, exactly 10×, the 120 s boundary, both checks true, a pill add, a backdated entry, a split entry). DECISIONS: D233. UI_DESIGN: the saved notice's second line. ARB: two strings plus their spoken twins. Case study 41: update the outcome line.

## Tests (TDD, `FakeClock`)
- 4 entries → no check; 5 → check.
- 9.99× → nothing; exactly 10× → unusual.
- Median with an even count; one outlier in the history doesn't move it.
- Bill entries are ignored.
- Double at 120 s → flagged; at 121 s → not.
- Both checks true → double.
- A pill add twice → double.
- A split entry is compared on paid.
- Widget test: the notice shows the second line and is announced.
- App-shell test: Add → 2000 → Chai → the line shows → Undo removes the entry.
