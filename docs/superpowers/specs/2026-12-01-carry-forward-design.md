# Carry forward: last cycle's balance joins the next cycle

> **Note (2026-12-01):** SPEC BR-26 is the authority; where this design differs, BR-26 wins. The carry start is pinned on Home's load (`PinCarryStart`), not by a migration or by onboarding. A mid-cycle carry start rounds down when the cycle holding it was tracked in full and up otherwise, as D242 sets out.

Status: draft for the owner's review. Date: 2026-12-01.

## Why

Today each pay cycle starts from zero: the pool `P` (SPEC BR-3) counts only *Got* entries dated inside the cycle. Money left at the end of a cycle disappears from the number, and an overspend is forgotten. The owner keeps their leftover in the same account, so every month they open *Fix my number* and type it back in. The *Fix my number* guard (D167) even pushes back on this, asking "Is all of it from this month?".

The owner wants hisaab to track the balance the way their account does. A leftover raises the next cycle, and a shortfall lowers it. No monthly fix should be needed.

## Goals

- The next cycle's pool starts with last cycle's balance, whether positive (left over) or negative (short).
- The balance runs on from cycle to cycle. Cycle N hands on what it received plus its own result, so after one correct fix the number stays in step with the account.
- The user can always see where the extra (or missing) money came from.
- Editing or back-dating an entry in an earlier cycle corrects the current number immediately.

## Non-goals

- No new entry type, no stored per-cycle balance, no rollover setting (PLAN §2: defaults, not settings).
- The Month story (BR-20) and *Last 5 months* (BR-21) keep scoring each cycle on its own result. `L` stays `I − B − E − NL − Sv` for that cycle alone.
- No change to the Add flow.

## Anti-goals

- **A hero bigger than the money.** D167 calls this the harmful error. Carrying must not make the number jump on upgrade, and must not count the same money twice.
- **A number that drifts from the ledger.** Nothing is stored that can go stale.
- **An overspend that is silently forgiven or silently doubled.**

## Approaches considered

| | Approach | Trade-off |
|---|---|---|
| **A (chosen)** | **Computed term.** The carry is worked out from the ledger on every load, like every other symbol in BR-3, and shown as a line. | Always right after past edits, can't double-post. It is not a list row, so it can't be swiped or edited. |
| B | **Posted entry.** On payday, post a hidden *Brought forward* *Got* or *Spent*, like a *Not logged* fix. | Visible as a row, but it goes stale when an earlier cycle is edited. It needs rewrite logic, risks duplicates like the recurring catch-up does, and adds a backup case. |

The owner picked A (2026-12-01): an honest number matters more than an editable row, because the point is to stop correcting by hand.

## The rule (new BR-26, Carry forward)

**Symbol.** `CF` is the money carried into this cycle. It is in paise and may be negative.

```
P = CF + I − K − B − S_prev − R_t − F_t        (plus BR-25's G and O_t, as today)
```

**Definition.** `CF` for a cycle is `H` (BR-18) as it stood at the end of the previous cycle's last day, with the ledger as it is now. That `H` includes the previous cycle's own `CF`, so the balance runs on. Equivalently, `CF` is the sum of every entry dated from the **carry start** up to the day before this cycle's start, counted the way `H` counts them:

- *Got*, including *Not logged* *Got*: plus.
- *Spent*: minus. This counts the cash that left (`paid`), others' parts included, as `S_prev` does (D226).
- *Saved* (rule or *Put in extra*): minus.
- *Got back* (BR-25 paybacks): plus.
- *Used* (BR-19) and card bills paid (D123): nothing. The money already left when it was saved, or was counted when the card was used.

The implementation must reuse `H`'s own counting, so the two can never disagree.

**Carry start.** `CF` only counts from a stored date, the *carry start*, and is 0 for the cycle that holds it:
- **Fresh install:** the start of the **first full cycle**, i.e. the next payday after onboarding. The install cycle never carries: onboarding back-posts the whole salary, and spending before the install was never logged, so its balance is unknown (owner, 2026-12-01).
- **Upgrade from a version without carry:** the start of the cycle that is current when the migration runs. Nothing changes until the next payday, so the hero doesn't jump. The current cycle may already include a fix with old money in it, but that fix *is* the true balance, so carrying it from here on is correct. Without this, every past fix *Got* (old money typed in again) would be counted twice.
- **Restore** of a backup without the field: the start of the cycle current at restore, as for an upgrade. A backup with it restores it.
- **Delete everything** clears it; onboarding sets it again.

**Worked example** (the owner's September, BR-20 page 2). September is the carry-start cycle, so its `CF = 0`. September's balance: `I = 45,000`, Spent `39,600`, Saved `1,000`, so `H_end = 4,400`. October's `CF = ₹4,400`, and on a 31-day October every day gets about ₹141 more (`A = floor(P / D)`). If September had ended "₹3,100 more than came in", October's `CF = −₹3,100`: about ₹100 less per day. If October also ends ₹2,000 short, November's `CF = 4,400 − 2,000 = ₹2,400`: the balance runs on.

## What changes, screen by screen

- **Home hero, days rail, forecast (BR-4 to BR-7), week bars (BR-6a), saved-yesterday note (BR-8):** they follow `P` as they do today. A rebuilt past day uses the same `CF` (the carry is fixed for the whole cycle). The saved-yesterday note still never shows on day 1.
- **States (BR-5):** a shortfall bigger than the new cycle's money puts it in *Over for the cycle* from day 1, with "Over by ₹X" including the carried part. *No income* (state 1) is unchanged: a carry alone doesn't switch the app on.
- **Spends:** the current and past cycles show one line near the top, e.g. "₹4,400 from September" or "₹3,100 short from September". It is hidden when `CF = 0`. The wording goes through design-content, and TalkBack reads it with spoken amounts.
- **Fix my number (BR-18, FR-FX):** `H` now includes `CF`. The title and helper stop saying "this month's money" and "Leave out money from before this month". The user types the money they hold to spend, old money included. **The guard stays** (owner, 2026-12-01), with the same trigger (`−gap > I ÷ 10`). It is reworded from "Is all of it from this month?" to a question like "Is all of it money you can spend?", and *No, some is older* becomes *No, some is kept aside*. Its job is now to keep an untracked emergency fund or other set-aside money out of the number. The "Count only this month's money." notice, BR-18's day-1 buffer note and E77 are rewritten to match. Final copy is decided with design-content.
- **Why Fix matters more now:** the old cycle reset corrected a forgotten log at the next payday (one reason D169 closed Q6). With a running balance a forgotten log stays until the user fixes it. This is accepted: the install cycle is kept out (above), and Fix is the one correction. A stronger pointer to Fix is out of scope.
- **Over-for-the-cycle copy (FR-HO):** "It starts again on payday" is no longer true when a shortfall carries. It needs rewording.
- **Can I afford it? (BR-24, owner 2026-12-01):** the check counts the money likely to carry into the next cycle, `CFnext`. This is BR-7's *spare at payday* before its rounding to ₹100 (`remaining − pace × (D − 1)`), the same forecast Home's range line shows, so the two screens agree. It may be negative, and it is one-off money, never monthly:
  - **`CFnext > 0`** counts like money already put away: `need = max(0, price − H − CFnext)`. *Yes, you can* and *Not yet*'s put-in count `n` both use this `need`. The monthly `spare` (and *Start saving*'s amount) stays from `room` alone, so it is sustainable. On *Start saving*, `T = need` (re-check: `need + S`), as today.
  - **`CFnext < 0`** shrinks only the card path, once: `spareCard = max(0, roundDown500(room + CFnext − floor × days))`. The card answer tests `need ≤ spareCard`, and its day amount is `floor((room + CFnext − need) / days)`. *Not yet*'s monthly `spare` is unchanged.
  - Step 2's helper says the money put away is money *outside hisaab*, so the leftover isn't typed in twice (copy via design-content).
  - The history gate is unchanged. With no finished, fully tracked cycle, `CFnext` still counts toward *Yes, you can*.
- **Ask AI export:** the prompt states the carried amount for the cycle.
- **Home-screen widget (FR-WG):** it runs the real `GetCycleSummary` on `ProjectedBook`, so it picks up `CF` with no separate logic, including across payday. `ProjectedBook` must be given the totals since the carry start, since today it holds only a window of entries. Rows after payday assume nothing more is spent this cycle (FR-WG-5), so they carry the rest of this cycle's money; that is accepted, the same as the widget's rows before payday, and the next app open corrects it (my call).
- **Backup (BR-16):** the carry start is one new key in the `settings` table, which backups already carry, so there is no schema bump. Older files restore without it and it is set as described above.

## Edge cases to specify (SPEC E-rows)

- Back-dated entry into the previous cycle: `CF` and today's `A` change at once. This replaces E6's "today's `A` doesn't change".
- A changing bill still *waiting* at a cycle's end: `H` keeps its estimate, so the carry includes it. If it is answered later, back-dated, the carry corrects itself.
- Payday change (BR-1a bridge): `CF` is everything from the carry start to the day before the bridge cycle's start. Changing back restores it exactly.
- Weekly and month-end cycles: the same rule.
- A carry start that falls mid-cycle after a payday change: it is rounded down to the start of the cycle that holds it when the first entry was saved on or before that start, and otherwise up to the day after that cycle ends, so the install cycle never carries and a fully tracked cycle is never skipped (D242).
- The 9-digit cap and large negative carries: no special case. Amounts stay `int` paise.

## Decided by the owner

- The shortfall carries as well as the leftover (2026-12-01).
- Approach A: computed, shown as a line, not an entry (2026-12-01).
- A fresh install carries from the next payday, not the install cycle (2026-12-01).
- The Fix guard stays, reworded for set-aside money (2026-12-01).

## My calls (the owner can overrule)

- The balance runs on (cumulative), rather than carrying only the previous cycle's own result. It has to: carrying only the previous result would turn September's leftover, spent in October, into an October "shortfall".
- A stored carry start, so upgraders see no jump and old fixes aren't counted twice.
- The Month story and *Last 5 months* keep per-cycle scoring.
- *Can I afford it?* uses the unrounded forecast, not the "about ₹X" figure, so the check stays exact in paise.
- *No income* stays as it is.
- The widget's after-payday rows are accepted as they come out of the projection (explained to the owner and left as a known limit, 2026-12-01).

## Left to the builder

- (Settled while planning: the carry start is the `carry_start` key in `settings`; no migration. While it is unset, `CF = 0`, which is right for both a fresh install and an upgrader in the cycle they are in. Home's load sets it.)
- The query shape for `CF`: one `SUM` over `[carry start, cycle start)`, mirroring `H`.
- Exact ARB keys. The copy itself is decided with design-content.
- The new DECISIONS row and the SPEC, UI_DESIGN and PLAN updates in the same change.
