# Paid for others: design

Status: approved by the owner on 2026-11-27 (mockup [55](../../design/mockups/55-paid-for-others.html), the recommended options, plus E1 shown after **every** *Spent* save).
Becomes SPEC BR-25, FR-PO-1 to FR-PO-6, E168 to E185, D225 to D232 and PLAN M13. It replaces "splitting" in SPEC §1.2 *Not in v1*.

## 1. Problem

A user pays ₹2,400 for dinner with Rahul, Priya and Amit. ₹600 is their spending, and ₹1,800 left their bank but should come back from three named people. Today hisaab can only count the whole ₹2,400 as spending, or the ₹600 and forget the rest. Neither answers "how much can I safely spend today?" honestly, and neither remembers who owes what.

## 2. Scope

In:
- Split a typed *Spent* entry with named people: even by default, uneven by tapping a person's amount.
- Ways in: a **Split** action on the snackbar shown after every new *Spent* save, and a **Some was for others** row in the edit tray.
- **Coming back**: one row per person with what they still owe. Reached from a Home nudge line and a Settings row.
- **Got it back**: per person, any amount up to what they owe, applied oldest entry first, with Undo.
- **Won't pay**: what a person still owes becomes the user's own spending, with Undo.

Out (mockup 55 "maybe" or "rejected"): Remind (needs `share_plus`), a UPI link, *you owe someone*, split rules on bills, a Spends card, an Ask AI line, groups or trips, and sync.

## 3. Words

| Word | Meaning |
|---|---|
| **Paid** | What left the user's pocket for an entry: the stored `amount_minor` |
| **Share** | The part of an entry one other person owes (`entry_shares`) |
| **Others' part** | The sum of an entry's shares |
| **Your part** | Paid − others' part. This is the entry's spending everywhere spending is shown or summed |
| **Got back** | Money a person paid back (`paybacks`). It is never income |
| **Coming back** | A person's balance: their shares − their paybacks, shown only when above ₹0 |

## 4. BR-25 Paid for others

### 4.1 What can be split
- Only a *Spent* entry the user typed: no `recurring_id`, not *Not logged*, not *Saved*, *Used* or a card bill paid.
- Up to **9** other people per entry, each with a share of at least ₹1. Your part may be ₹0 (paid wholly for others).
- **Even split** with `n` people besides you: each share is `floor(paid ÷ (n + 1))` whole rupees, and your part is what is left, so any remainder is yours. ₹2,400 with 3 people gives 600 / 600 / 600 / 600, and ₹1,000 with 2 people gives 333 / 333 and ₹334 for you.
- **Uneven:** typing a person's share keeps the other people's shares and sets your part to the difference. A share is refused (keypad shake) when it would make your part negative. Picking or removing a person afterwards re-splits evenly.
- **Clearing the split:** picking nobody and tapping *Done* removes every share. The entry is wholly yours again.
- **Heads (R5):** E169 counts *you* among the people, so with ₹5 you can add up to 4 others (each share at least ₹1).
- **Typed to ₹0 (R9):** a share typed down to ₹0 drops that person from the split on *Done*.

### 4.2 The maths (cautious, D226)
The ₹1,800 left the user's bank today but isn't their spending. It comes out of the **pool** and stays out of **today's spending**, as a *Not logged* fix does (BR-18). New symbols, with the rest as in BR-3:
- `O_t`: the others' parts of typed *Spent* entries dated today.
- `G`: *got back* amounts dated from the cycle start to today.
- `S_today`: the **your part** of typed *Spent* entries dated today.
- `S_prev`: the **paid** amount of *Spent* entries before today. Cash left, whoever it was for.
- `V_prev` (pace, BR-7): the **your part** of typed *Spent* entries before today.

```
P = I + G − K − B − S_prev − R_t − F_t − O_t
```

Worked example (README: today Mon 26 Oct, 9 days left, P = ₹16,650, A = ₹1,850, ₹420 lunch):

| Step | P | A | S_today | Hero |
|---|---|---|---|---|
| Before dinner | 16,650 | 1,850 | 420 | 1,430 |
| Dinner ₹2,400 saved, not split | 16,650 | 1,850 | 2,820 | 970 over today |
| Split with Rahul, Priya and Amit (O_t = 1,800) | 14,850 | 1,650 | 1,020 | **630** |
| Rahul pays ₹600 back today (G = 600) | 15,450 | 1,716 | 1,020 | **696** |

The next day the dinner's full ₹2,400 is in `S_prev`, and `G` keeps Rahul's ₹600, so the pool carries on with no jump.

### 4.3 Balances and paybacks
- A person's **coming back** = their shares − their paybacks (all time, any cycle). People at ₹0 or below are left out of *Coming back*, but stay as name chips.
- **Got it back** takes ₹1 up to the person's coming-back amount and is dated today. It adds to `G`.
- **Oldest first** (display only): paybacks clear a person's shares in entry-date order (then by entry id), so the slip shows cleared entries struck through and one partly cleared entry as "₹500 of ₹600".
- **Won't pay** removes the person's still-owed amount from their shares, **newest entry first** (the shares paybacks haven't cleared). A share that reaches ₹0 is deleted. Those entries' your part grows. Undo puts the old share amounts back.
- Deleting a split entry deletes its shares, and Undo restores them. If paybacks already exceeded the person's remaining shares, their balance is at or below ₹0 and they leave *Coming back*. Nothing is refunded (E176).

### 4.4 Editing a split entry
- Changing the amount in the edit tray keeps the shares if their sum is still at most the new amount. Otherwise it re-splits evenly among the same people (E172).
- Changing the kind to *Got* deletes the shares (E173).
- An edit that leaves too little for every head to get ₹1 clears the split (SaveEntry re-split rule).

### 4.5 People
- A person is a typed name: trimmed, 1 to 20 characters, and unique ignoring case ("rahul" picks the existing Rahul). No contacts permission, no phone numbers.
- Chips are ordered by `last_used_at`, newest first, and every split touches the people in it.

## 5. Screens (FR-PO)

**FR-PO-1 Saved snackbar.** After the Add tray saves a **new *Spent*** entry (a tile tap, *Save in {name}* or the *your usual* pill), Home shows "Saved ₹2,400 to Food" with **Split** and **Undo** for 4 s (D105: with TalkBack it stays until dismissed). *Undo* deletes the entry. *Split* opens the split sheet for it. The pill's existing "Added ₹20 to Chai" notice gains *Split* in the same way. Edits and *Got* saves show no snackbar.

**FR-PO-2 Edit tray row.** On the category step of the edit tray, for a splittable entry (§4.1) whose amount, kind, date and note are unchanged, a 48dp `sunk` row "Some was for others" (or "Split with 3" when already split) sits under the tiles. A tap closes the tray without saving and opens the split sheet. New-entry trays never show it (CLAUDE.md entry speed).

**FR-PO-3 Split sheet** (mockup 55, S1). This is a keypad-sheet route like the bill sheet. Its title is "Who was it for?" and the slip shows the entry's category, date and **paid** amount.
- Rows: *You* first, then each picked person with their share. The foot reads "₹1,800 comes back to you".
- Name chips (picked = `ink` fill with a check), then a dashed **+ Name** chip that opens a text field ("Their name", `TextInputAction.done`).
- Tapping a person's amount swaps the chips for a compact keypad (§4.1 uneven), and *You* shows "Takes the difference".
- One marigold key, **Done**, saves the split in one transaction and closes the sheet. It never adds an entry. A failed save shows "Couldn't save. Try again." and keeps everything.

**FR-PO-4 Home line.** This is the lowest item of the nudge slot, after the missed-log line, in the due-soon row's shape: "₹3,300 to come back from 3 people", or "from Rahul" for one person. It shows whenever anyone owes anything and nothing above it holds the slot, and it opens *Coming back*. It is not marigold.

**FR-PO-5 Coming back page.** Open it from the Home line or from **Settings › Money › Paid for others**, whose subtitle is "₹3,300 to come back" or "Nothing to come back".
- The total, "from 3 people · not counted as your spending", then one row per person (initial in the well, name, "Movie, Cab, Dinner · since 18 Oct", amount, chevron), ordered by amount, largest first.
- The empty page reads "Nobody owes you anything right now."

**FR-PO-6 Person slip, Got it back and Won't pay.**
- **Slip:** the eyebrow "COMING BACK FROM RAHUL", the amount, then the outstanding entries oldest first (cleared ones struck through, partial as "₹500 of ₹600"). A marigold **Got it back** key, then a `sunk` **Won't pay** key.
- **Got it back:** "How much did Rahul give?" with a keypad, an *All of it* chip, a slot line "₹500 still to come back" or "All back", and **Save**. After saving, *Coming back* shows "Got ₹1,000 from Rahul" with Undo.
- **Won't pay:** "Rahul won't pay?" with "The ₹1,500 becomes your own spending." and two keys: `sunk` **Count it as mine** and plain **Keep waiting**. Then "₹1,500 counted as yours" with Undo.

**Entry rows** (Today, Every entry) for a split entry show **your part** as the amount, and "Food · ₹2,400 paid · split with 3" as the second line.

## 6. Data (schema v8, migration 008)

```sql
CREATE TABLE people (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL CHECK (length(name) BETWEEN 1 AND 20),
  last_used_at TEXT NOT NULL
);
CREATE UNIQUE INDEX people_name ON people (name COLLATE NOCASE);
CREATE TABLE entry_shares (
  entry_id INTEGER NOT NULL,
  person_id INTEGER NOT NULL,
  amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
  PRIMARY KEY (entry_id, person_id)
);
CREATE TABLE paybacks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  person_id INTEGER NOT NULL,
  amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
  date TEXT NOT NULL,
  created_at TEXT NOT NULL
);
```

- `Entry.amount` becomes **your part**. `Entry.shares` (a list of `EntryShare(personId, amount)`) and `Entry.paid` (= amount + others' part) are new, and `Entry.draft` uses `paid`. This keeps every spending reader (Spends, insights, limits, the month story, Ask AI and its CSV, habits, week bars) correct without touching it.
- Backup already dumps every table, and restore of an older file migrates it, so nothing changes in `lib/backup/`.

## 7. Edge cases

| ID | Case | Expected |
|---|---|---|
| E168 | Even split leaves a remainder (₹1,000 with 2) | 333 / 333, you ₹334 |
| E169 | Paid ₹5 with 9 people | People past the 5th can't be picked (each share must be ≥ ₹1); the chip shakes |
| E170 | Typed share makes your part negative | Digit refused, shake, nothing changes |
| E171 | A name typed that exists in another case | Picks the existing person; no duplicate |
| E172 | Edit a split ₹2,400 entry to ₹1,000 (shares 1,800) | Re-split evenly: 250 × 3, you ₹250 |
| E173 | Edit a split entry's kind to *Got* | Shares deleted; Coming back drops |
| E174 | Split an entry dated yesterday | Today's numbers: `S_prev` unchanged (paid), pool unchanged; pace `V_prev` drops by the others' part |
| E175 | Got back more than owed | Refused: the keypad caps at the coming-back amount |
| E176 | Delete a split entry after a payback | Shares go; the person's balance may go ≤ ₹0 and they leave Coming back; Undo brings the shares back |
| E177 | A payback for a last-cycle entry | Dated today, adds to this cycle's `G` |
| E178 | Won't pay on a partly paid person | Only the still-owed amount moves, from the newest shares |
| E179 | Undo of Got it back / Won't pay / the save | Exactly the previous state, including the pool |
| E180 | Snackbar Undo after Split was tapped | Not possible: Split dismisses the snackbar |
| E181 | Split sheet save fails | "Couldn't save. Try again."; nothing written (one transaction) |
| E182 | Your part ₹0 | The entry row shows ₹0 and "₹600 paid · split with 1"; it counts nothing in spending |
| E183 | 2× text at 320dp on the split sheet with 9 people | The body scrolls, and the Done key stays pinned and in the window |
| E184 | Restore a v7 backup | Migrates; no shares, people or paybacks |
| E185 | A name of 21+ characters | The field stops at 20 |

**Names, dates and flow (R6, R10, R11).** "Since" is the date of the oldest entry still owed. On a split entry's row and in Coming back, an entry is named by its note when it has one, else by its category. Back from Got it back / Won't pay returns to the Coming back list. The Saved notice holds back the daily-nudge ask while it shows.

## 8. Decisions

| ID | Decision | Why |
|---|---|---|
| D225 | Splitting moves into v1 as M13 | The owner asked (2026-11-27) |
| D226 | Money owed is out of the pool until it comes back (cautious) | "Safe to spend" stays safe if a friend never pays (mockup 55, option B) |
| D227 | `Entry.amount` is your part; `paid` is the stored amount | Every spending reader stays correct untouched; only the pool needs `paid` |
| D228 | Paybacks are their own table, never a *Got* entry | They are not income; Spends' money-in and the income split stay the salary |
| D229 | A Split snackbar after every new *Spent* save | The owner chose findability over a quieter save (2026-11-27) |
| D230 | Paybacks settle per person, applied oldest first for display only | Real paybacks are round sums covering several entries; the balance is always shares − paybacks |
| D231 | People are typed names, unique ignoring case, no contacts | No permission, no personal data beyond a first name |
| D232 | The Coming back line is the nudge slot's lowest item, with a Settings row as the always-there door | It must not starve the bill, reached, install or missed-log lines |
