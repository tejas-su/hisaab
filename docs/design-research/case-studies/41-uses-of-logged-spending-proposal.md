# 41. What else the logged spending can do: a map of uses, and what is still open

> **Outcome (2026-11-27): ideation and desk research. Not approved.** Nothing here changes SPEC, PLAN, UI_DESIGN, DECISIONS or code. It follows case studies 39 (tracking other apps) and 40 (analytics for the maker). It goes to `design-product`.

## Question
The owner asked: "How can we make use of the logged data? We have all the user's spending on the phone. What can be done with that?"

## Method
- **Inventory first.** I read the outcomes of case studies 32–38 and DECISIONS D200–D229, so that built or decided uses aren't proposed again.
- **Light desk research** on the three uses nobody had covered: entry guards, spotting repeat spends that look like bills, and seasonal memory. The sources are vendor help pages and blogs, so treat them as precedent, not evidence.
- **No user data or test.** Every "value" below is my judgement.

## 1. What the data already does
The spending already powers more than it seems. Each use answers the one question, *how much can I safely spend today?*

| Use of the data | Where | Status |
|---|---|---|
| Today's share, days rail, range forecast ("does it last till payday at this pace?") | Home, BR-3, BR-7 | Built |
| Where it went, biggest spend, last-cycle comparison, income split bar | Spends, BR-14, BR-21 (case study 35) | Built |
| Month story, a look back at a finished cycle | Spends, BR-20 (case study 37) | Built |
| *Your usual*: one-tap add of the spend you make at this time | Add, BR-17 (case study 32) | Approved |
| Missed-log line and Daily nudge on a day a habit is missing | Home, BR-22 | Built |
| *Fix my number*: true-up when the log has drifted | BR-18 (case study 34) | Built |
| *Can I afford it?*: one-off check | Spends, BR-24, D217 | Approved |
| Savings with a target and done-by estimate | BR-23, D212 | Approved |
| Ask AI export: the user's own numbers in a prompt they preview | BR-15, D15 | Built |
| Backup and restore | BR-16 | Built |

**Already rejected, so not reopened:** a general what-if simulator, a Goals screen (D211, D218), search (D113), streaks, personality copy, savings rate, category colours, merchant lists (case study 36 §6).

## 2. Uses still open
The data can do four jobs: **look back** (well covered), **look ahead**, **guard the log**, and **save effort**. The gaps are in the last three.

### A. Guard the log: catch a wrong entry as it's made (new)
A typo such as ₹2000 for ₹200 silently ruins today's number, and the user may not notice for days. That's G1 in case study 33 ("the number goes wrong silently").
- **Precedent:** business expense tools (Expensify, Zoho Expense, Oracle) flag duplicates on amount, date and currency at entry, and let the user mark "not a duplicate". **No consumer tracker was found that warns about an unusual amount.**
- **For hisaab:** no dialog (D4: Undo, not confirmations) and no new tap (the entry-speed rule). The one place is the notice that already shows after every new *Spent* save (D229, the *Split* notice). It could add a quiet clause:
  - Unusual amount: "₹2,000 to Chai · usually ₹20". The test is that the amount is at least 10× the category's usual amount, which the habits engine already knows (BR-17).
  - Possible duplicate: "Same as 1 min ago". The test is the same amount and category within 2 minutes.
  - The notice would need *Undo*. Today a save from the tray has none (SPEC FR-AD, line 256), so this is a change.
- **Risks:** the notice slot is shared with *Split* (D229). A ₹2,000 Chai might be a real treat for the office, and the copy must not judge (D9: no shame moment). Ten times is a guess to tune.
- **Value: high. Cost: low.** No new screen, and it reuses the habit data.

### B. Spot repeat spends that are really bills (new)
If someone logs ₹199 under *Fun* around the 5th of each month, that's a bill being logged by hand. Each month it drains one day's share instead of being set aside on day 1, which is the whole point of BR-3.
- **Precedent:** Copilot finds likely recurring payments at onboarding for the user to review, matching on a name fragment, a date window and an amount range. Rocket Money does the same from bank data. Both rely on merchant names, which hisaab doesn't have.
- **For hisaab:** a rule over its own entries, not a model. The same category, the same amount (±5%) and a day of the month within ±3, in **3 cycles running**. Show one line in Spends: "₹199 in Fun on about the 5th, 3 months running. Make it a bill?" The action opens the existing bill sheet prefilled. Then show it once per match, with *Not a bill* remembered.
- **Risks:** without names, two different ₹199 spends could match. Showing the match and letting the user confirm handles that. It needs about 3 months of data, so it does nothing in the first quarter.
- **Value: medium-high.** It makes the daily number more honest. **Cost: medium.** It needs a detector, one Spends line and a remembered dismissal.

### C. Look ahead: remember what happened at this time last year (new, later)
Diwali, school fees and insurance are the biggest shocks in an Indian household, and they come once a year. Case study 33's G2 covers yearly *bills* the user knows about. This is the *unplanned* version.
- **Precedent:** only Indian vendor blogs (Billcut, TimelyBills) describe festival modes or "last year's festival" nudges, as concepts. No shipping app was confirmed. The standard advice is to look at last year and set money aside monthly (Home Credit, N26).
- **For hisaab:** when a cycle begins, if the same cycle a year ago spent at least 1.5× a normal cycle, show one line: "Last November you spent ₹18,000 more than usual." Its action is the existing *Start saving* from *Can I afford it?* (D220).
- **Risks:** it needs **12+ months of data**, so nothing shows for a year after install, and it relies on a restored backup when someone changes phones. A one-year coincidence could look like a pattern.
- **Value: medium, and later.** Put it on the roadmap for the app's second year.

### D. Save effort: let the data fill in the rest (small)
- **Spread a big one-off over the cycle?** Rejected. It changes BR-3, and *Can I afford it?* already covers planned big spends.
- **Pick a sensible default note** (for example "Auto") from the category's past notes. This has low value because notes are optional, and it risks surfacing private text, so don't.
- **CSV export** (case study 33, G4, unfinished). The data goes to a spreadsheet or a CA. It's planned already, so finish it rather than invent more.

### E. Weekday-shaped daily share (explore only)
If Saturdays are always heavy, the daily share could be shaped by weekday (more on Saturday, less on Tuesday). This changes the core formula (BR-3), makes "today's share" harder to explain, and has no evidence behind it. Case study 36 #8 already proposed the softer form, a weekday *sentence*. **Not recommended now.**

## Recommendation
1. **A. Entry guard** first. It protects the one number, costs one clause in an existing notice, and every user benefits from day 1. It needs the notice-slot decision with D229, an Undo on tray saves, and copy from `design-content`.
2. **B. Make it a bill?** next. It improves the daily number for anyone who logs subscriptions by hand.
3. **Finish CSV export** (G4) before inventing new reports.
4. **C. Last-year memory:** put it on the roadmap for when installs are 12 months old.
5. Leave E alone. Case study 36's remaining items (#2 the neutral last-cycle line, #3 the cycle grid, #8 the weekday sentence) are still open there and aren't repeated here.

## Open questions for the owner
- Can the post-save notice carry *Undo* and a guard clause alongside *Split* (D229), or does the guard need its own notice?
- Is "10× your usual" the right line, or should the guard catch only an extra zero (exactly 10× or 100×)?
- Should *Make it a bill?* appear in Spends, or on Home's nudge slot (D214's one-line pattern)?

## Sources
- [Expensify: duplicate detection](https://help.expensify.com/articles/new-expensify/reports-and-expenses/Duplicate-Detection)
- [Zoho Expense: detect duplicates](https://www.zoho.com/expense/kb/admin/expenses/detect-duplicates)
- [Oracle: detection of duplicate expenses](https://docs.oracle.com/en/cloud/saas/financials/24b/fawde/detection-of-duplicate-expenses.html)
- [Copilot: create recurrings](https://intercom.help/copilotmoney/en/articles/3760068-create-recurrings) and [optimize recurrings](https://intercom.help/copilotmoney/en/articles/3783499-optimize-recurrings)
- [Rocket Money: bills and subscriptions](https://help.rocketmoney.com/en/articles/2185531-managing-your-bills-and-subscriptions)
- [Billcut: festival modes in budget apps](https://www.billcut.com/blogs/budget-apps-cultural-festival-modes)
- [TimelyBills: festive spending](https://www.timelybills.app/blog/smart-spending-during-festive-season)
- [Home Credit: irregular and seasonal expenses](https://www.homecredit.co.in/en/how-to-plan-for-irregular-and-seasonal-expenses)
- [N26: seasonal budgeting](https://n26.com/en-it/blog/seasonal-budgeting)
