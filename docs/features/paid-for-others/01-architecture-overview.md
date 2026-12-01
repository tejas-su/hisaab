# Paid for others Architecture Overview

## 1. Purpose
When the user pays for friends (a dinner, a cab), they split the entry with named people. Only the user's part counts as spending; what others owe stays out of the pool until it comes back, so "safe to spend" stays safe if a friend never pays (D226). The app tracks who owes what and lets the user record paybacks or write a debt off. Rules: SPEC BR-25 and FR-PO (§4.10).

## 2. Entry point
- **Saved notice:** after a new *Spent* save, `SavedNoticeListener` (wrapped around Home and Spends in `lib/app/routes.dart`) shows "Saved ₹2,400 to Food" with *Split* and *Undo*. *Split* calls `openSplit`, which re-reads the entry with `LedgerRepository.byId` and seeds the sheet from what is stored now (it may have been edited since the notice showed); a deleted entry opens nothing.
- **Edit tray:** a "Some was for others" row on the category step (`lib/add_entry/presentation/widgets/split_row.dart`) closes the tray and opens the split sheet.
- **Coming back:** from the Home line (`ComingBackSlot`, lowest nudge item) or Settings › Money › Paid for others (`PaidForOthersSettingsRow`). Both call `openComingBack`.

## 3. Data flow
```
Split sheet (SplitSheet)
  → SplitBloc (SplitEntryRequested)
    → SplitEntry use case (re-reads the entry by id, validates against the stored paid and kind)
      → SharesRepository.setShares (SharesRepositoryImpl)
        → SharesLocalDataSource (sqflite: people, entry_shares)
          → SharesMapper → EntryShare / ShareRecord
            → ledger change stream → Home / Spends reload (GetCycleSummary → SafeToSpend)

Coming back (ComingBackPage)
  → ComingBackBloc (load / GiveBack / WriteOff / Undo events)
    → GetComingBack | GiveBack | WriteOff | UndoGiveBack | UndoWriteOff
      → SharesRepository (paybacks, shares)
        → ComingBack.balances (shares − paybacks, oldest-first display)
          → ComingBackReady (rows, notice) → list, person slip, sheets
```
`GetCycleSummary` sums paid, your part, `O_t` (others' parts today) and `G` (got back); `SafeToSpend` takes them into the pool (BR-25 §4.2).

## 4. Key classes
| Class | Layer | Responsibility |
|---|---|---|
| `SplitSheet`, `SplitSlip`, `SplitChipsBody`, `ShareRow` | split/presentation | The "Who was it for?" keypad sheet |
| `SplitBloc` | split/presentation | Editing state: picked people, even or typed shares, save |
| `ComingBackPage`, `PersonSheet`, `GotBackSheet`, `WontPaySheet`, `RenamePersonSheet` | split/presentation | Coming back list, person slip, Got it back, Won't pay, rename (D247) |
| `ComingBackBloc`, `GotBackBloc` | split/presentation | List, give back, write off, Undo; the keypad amount |
| `SavedNoticeBloc`, `SavedNoticeListener` | split/presentation | The Saved snackbar; Undo deletes the entry; holds back the nudge ask |
| `ComingBackSlot`, `PaidForOthersSettingsRow` | split/presentation | Home line and Settings row |
| `SplitMaths` | ledger/domain | Even split, heads, typed shares, validation (pure) |
| `ComingBack` | ledger/domain | Balances per person, oldest-first settling, "since" |
| `SplitEntry`, `GetComingBack`, `GiveBack`, `WriteOff`, `UndoGiveBack`, `UndoWriteOff` | ledger/domain/usecase | One action each, `TaskEither` |
| `SharesRepository` / `SharesRepositoryImpl` | ledger domain / data | People, shares, paybacks |
| `SharesLocalDataSource`, `SharesMapper` | ledger/data | sqflite rows and mapping |
| `Person`, `EntryShare`, `ShareRecord`, `Payback`, `PersonBalance` | ledger/domain/entities | Immutable values |
| `migration_008_paid_for_others.dart` | core/db | Tables `people`, `entry_shares`, `paybacks` (schema v8) |

`Entry.amount` is your part and `paid` is the stored amount (D227), so every spending reader stays correct untouched.

## 5. State variants
- `SplitState`: `SplitLoading`, `SplitEditing`, `SplitSaving`, `SplitSaved`.
- `ComingBackState`: `ComingBackLoading`, `ComingBackReady` (with `ComingBackNotice`: `GotNotice`, `WrittenOffNotice`), `ComingBackFailed`.
- `SavedNoticeState`: `SavedNoticeIdle`, `SavedNoticeShown`, `SavedNoticeUndone`, `SavedNoticeUndoFailed`.
- `GotBackState`: one value class (amount, remaining, shake).

## 6. Failure types
- `NotSplittableFailure`: the entry is recurring, *Got*, *Not logged*, *Saved* or *Used*.
- `InvalidSplitFailure`: a share below ₹1, a sum above paid, or more than 9 others.
- `InvalidNameFailure`: a name empty or over 20 characters.
- `PersonNameTakenFailure`: a rename to a name another person has, ignoring case (E199); nothing is written, and the rename sheet says "Someone is already called Priya." through `ComingBackReady.nameTaken`.
- `EntryNotFoundFailure`: `SplitEntry` found the entry deleted since the sheet opened; nothing is written.
- Database errors surface as `Failure`; the sheets show "Couldn't save. Try again." and keep input. `ComingBackBloc` clears that line when a *Got it back* or *Won't pay* sheet opens and when the next save or Undo starts, since a failed save writes nothing and so triggers no reload.

## 6a. Writes that check the stored entry
- `SplitEntry` checks the shares against the entry as stored at save time (`LedgerRepository.byId`), not the copy the notice or tray handed over: an entry edited down from ₹2,400 to ₹1,000 refuses 3 × ₹600 instead of storing a negative your part.
- `UndoWriteOff` re-reads each entry in the outcome. An entry deleted in the Undo window is skipped. An entry whose old shares, put back beside its other people's current shares, would add up to more than it now paid (edited down) is skipped too and keeps the written-off amounts, so your part never goes below ₹0. Every other entry is put back; nothing is written when none fits.
- Onboarding's *start fresh* (`RecurringLocalDataSource.startFresh`) clears `entry_shares`, `paybacks` and `people` with `transactions`, in the same transaction.

## 7. External dependencies
- `ledger` (entries, `SaveEntry` re-split rule, `SafeToSpend`, `GetCycleSummary`), exposed through `ledger.dart`.
- Core: `MoneyFormatter`, `Clock`, `Haptics`, shared slip and `HisaabSnackbarBar` in `lib/core/widgets`, `SettingsRow` moved to `lib/core/widgets`.
- Add tray (`AddEntryBloc`) reports what it saved so the notice can offer Split. No new packages, no network.

## 8. Design spec
SPEC BR-25 and §4.10; `docs/superpowers/specs/2026-11-27-paid-for-others-design.md`; mockup 55 (`docs/design/mockups/55-paid-for-others.html`); D225 to D236.

## 9. Known limitations / TODOs
- No Remind action and no contacts: people are typed names (D231).
- Wiring in `lib/core/di` and `lib/ledger/di` and `lib/app/routes.dart` is covered by the app-shell widget tests only, not line coverage.
- The on-device walkthrough (light, dark, 2x text) was not run: no device was connected at build time.
