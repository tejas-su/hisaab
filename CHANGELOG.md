# Changelog

All notable changes to **hisaab•** are recorded here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Entries cite the decision log (`D…`) and spec IDs (`BR-`, `FR-`) in [docs/](docs/) so each change can be traced to its reasoning.

The app is Android-only and built for Indian users (INR). Dates are `YYYY-MM-DD`. Versions are `pubspec.yaml` versions (`name+build`).

## [0.1.3+5] - 2026-12-02

Database schema **v10**; backups are v10 too. Older backups restore as before.

This is the first build that can receive the in-app update prompt from 0.1.2+4 (D248).

### Added
- **Card check** (BR-27, D250 to D253, mockup 58). See how you are doing with a credit card, on the card's own bill sheet.
  - A card bill's amount sheet has *Paid it all* and *Paid part of it* in place of *Save*. A payment entered on or before the due date counts as on time without asking. One entered later asks "Paid by {date}?" once (D250).
  - The card's bill sheet shows the last 6 answered payments as "k of n" for *Paid it all* and *Paid on time*, *Limit used* from the newest full payment against a 30% mark, and one tip. Nothing is added to Home or Spends (D251).
  - *Card limit* and *Interest* (a rate a month, typed as 3, 7, 5 for 3.75%) are optional rows on a card bill. *Add a bill* still asks only three questions (D252).
  - Ask AI adds the limit, interest and card check to the card's own line. An export with no card answers is unchanged (D253).
  - New columns `transactions.card_paid_full`, `card_on_time`, `recurring.card_limit_minor` and `card_interest_bp` (migration 010).
- **A damaged database is set aside, not a dead end** (FR-ON-1, BR-16, D249). If the app finds its database damaged, it keeps the file aside as `hisaab.db.damaged`, starts fresh, and onboarding says so above *Restore a backup*. *Delete everything* also deletes the damaged copy.

### Changed
- **Got it back** opens with the whole amount owed already typed, so a full payback is one tap on *Save*. The first key replaces it for a partial payback (FR-PO-6, D255).
- **The database stays quick as it grows** (NFR-13, D249). Three new indexes (migration 009) make Home's totals about ten times faster on years of entries. Space freed by deletes is given back to the phone, and a restore, *Undo restore* or *Delete everything* gives it back at once. The first open after updating tidies the file once.

### Security
- No database encryption, backup password or in-app lock, on purpose. The app's sandbox and Android's own encryption protect the data, and a lost key or password would lose it. See [docs/security/README.md](docs/security/README.md) (D254).

## [0.1.2+4] - 2026-12-01

Database schema **v8**; backups are v8 too. Older backups restore as before.

### Added
- **Paid for others** (BR-25, FR-PO, D225 to D236). Split a *Spent* entry with friends and track what is coming back.
  - Every new *Spent* save shows "Saved ₹50 to Chai" with *Split* and *Undo* (D229). An entry can also be split from the edit tray.
  - The split sheet shares the amount evenly or by typed shares. You count as one of the heads, every head needs at least ₹1, and a share typed to ₹0 drops that person (D233). An edit that leaves too little for everyone clears the split (D234).
  - People are typed first names, unique ignoring case. No contacts and no permission (D231).
  - Money owed stays out of today's share until it comes back, so the number stays safe if a friend never pays (D226). Spending totals count only your part (D227).
  - **Coming back** shows who owes what and since when, with a person slip per friend: *Got it back* records a payback and *Won't pay* writes it off. Paybacks are not income (D228, D230, D235).
  - A *Coming back* line on Home sits below the other nudge-slot lines, and a Settings row is always there (D232).
  - A person can be renamed from their slip; a name someone else already has is refused (D247).
  - New tables `people`, `entry_shares` and `paybacks` (migration 008).
- **Carry forward** (BR-26, D237 to D242). Last cycle's balance, left over or short, now joins the next cycle, so you no longer retype it through *Fix my number* each month.
  - Worked out from the ledger on every load, never stored as an entry. Spends says "₹4,400 carried in from September." or "₹3,100 short, carried in from September." (D240).
  - Counted on Home, Spends, Ask AI, the widget's projection and *Can I afford it?*, which can use what's spare at payday (D239).
  - It starts from the first fully tracked cycle, so an upgrade does not move today's number and a fresh install's partial first cycle is never carried (D238, D241, D242).
  - The Month story and *Last 5 months* still score each cycle on its own result.
- **In-app updates** through Google Play (D199, D248). On a cold start, a newer Play build opens Play's *Update available* dialog and downloads in the background; Home then says "A new version is ready." with *Restart*. A *No thanks* is remembered for that build, so only a newer one asks again. The first prompt appears for the release after this one, as only builds with this code can ask.
- **Up to 12 categories of your own** (BR-11, D243 to D246). The grid's last tile is always *More*. It opens the whole catalogue: your own categories past the grid, then ready-made categories that save in one tap and are made on first use. A name box narrows the list, and a name nothing matches gets *Save in "…"*. Undo after a save that made a category hides it again.

### Changed
- **Fix my number** copy: "How much money do you have left?", with *No, some is set aside* for money kept aside (D240).
- The dashed *New* tile and its name step on the Add tray are gone; categories are made from *More*. Settings' *Add a category* is unchanged (D245).
- The *Can I afford it?* sheet rises on `surface` so it reads as its own layer in dark mode (D224).

### Fixed
- The split sheet's name field and *Done* stay above the keyboard (D247).

## [0.1.1+3] - 2026-11-26

Database schema **v7**; backups are v7 too. Older backups restore as before.

### Added
- **Saving up to a target** (BR-23, D212 to D216). A saving can have an optional *Saving up to* amount, and shows when it will be done ("done by …") from what is set aside each cycle.
  - Once the set-aside money reaches the target, the saving posts nothing more. The last put-in posts only the gap. A later *Used* that drops it below the target starts it again (D213).
  - Because a saving with a target reserves only its capped put-ins, a target can raise today's share, and the app says so (D216).
  - Reaching a target shows one quiet line on Home, once per target, and no notification (D214).
  - The target and its estimate are in the Ask AI export (D215).
  - New columns `recurring.target_minor`, `target_reached_for` and `target_reached_on` (migration 007).
- **Can I afford it?** (BR-24, FR-SP-9, FR-WG-9, D217 to D223). A card on Spends checks one purchase and gives one answer: *Yes, you can*, *Yes, without a loan* or *Not yet*, worked out from next cycle's income less bills and savings.
  - *Start saving* turns the answer into a saving named for the item, with the money still needed as its target, starting the day after payday (D220).
  - Checking an item you already save for (same name) starts from that saving and updates it instead of adding a second one (D221, D222).
  - A card purchase is planned against the next cycle and logged on the day the card bill is paid (D219).
  - It needs income to be set up: a salary or any *Got* entry (D223). Undo of a new saving also removes the put-ins it posted.
  - Also reachable as a **Can I afford it?** app shortcut (long-press the app icon).
  - A general what-if simulator, a Goals screen and an *Emergency* preset stay out of the app (D211, D218).
- **Daily nudge** (BR-22, FR-SE-7, D200 to D205). One local evening notification that reminds you to add what you usually spend, so today's number stays true.
  - Timed from your own pattern: it fires 90 minutes after the window in which you usually log a habit (*your usual*, BR-17), never later than 22:00. Someone with no regular habit yet gets one general nudge at 20:00 after two weeks of use.
  - Skipped on days you already added that category, and cancelled the moment you do. It is planned for today and tomorrow each time the app starts, resumes or saves.
  - Backs off by itself: after three ignored nudges in a row it rests for 30 days, then comes back. A nudge counts as worked if you add something within an hour of it.
  - Three rotating phrasings, picked by the date, for both the habit nudge ("Chai today?") and the general one ("Anything to add today?"). The text never carries an amount or a note, and a locked screen hides it.
  - A tap opens the Add tray, exactly like the widget's Add key.
  - Off until you say yes. The question is asked once, right after your first tap on Home's missed-log line, and never again. It is skipped that time if it would cover the 4-second Undo of a one-tap add (D203).
  - **Settings › Reminders › Daily nudge** switch, under its own *Reminders* heading (D206). It reads off, with a line saying where to allow notifications, when the phone's permission is off. Opening Settings never shows Android's permission prompt.
  - New `nudge_state` table (schema v6). *Delete everything* clears it.
- The `in_app_update` package for Google Play in-app updates (D199). The code that uses it came in 0.1.2+4 (D248); this build shows no update prompt.
- **Month story line art and motion** (D210, mockup 53): each page sits over its own hand-drawn pattern, lines appear one after another (still when reduced motion is on), and Back is on the top line.

### Changed
- **The *your usual* pill** is filled, with a round icon well and an add cap (D207, mockup 51).
- **The Add tray's amount** is larger (Anek 76, the Home hero's size) when the tray has room, and a tall phone's spare height goes around the amount, with the keypad still pinned (D208, D209).
- Notification code now goes through one shared `NotificationHub`, so bill reminders and nudges can both receive taps. Bill reminders behave exactly as before.
- Opening the app clears a nudge that is already showing, because Home asks the same question (D205).

### Fixed
- Going back from Settings after a restore no longer shows an error.

### Deferred
- **Adding the amount from the notification** (Part 2 of the nudge: *Add ₹20* and *Other amount* buttons). Left out on purpose as too complicated for now (D204). The specification stays in SPEC BR-22.9 to BR-22.11, marked *Deferred*. The copy for it is already in `app_en.arb`.

## [0.1.0+2] - 2026-11-14

### Fixed
- **Release builds crashed on launch.** R8 stripped the code WorkManager builds by reflection (`WorkDatabase_Impl`), so every release build, including Play closed-testing `0.1.0+1`, crashed in `InitializationProvider`. Added keep rules in `android/app/proguard-rules.pro` for Room databases, WorkManager workers and the Gson rules the notification plugin needs (D198). Every release is now checked as a release build on a device before upload.

### Added
- **Month story** (BR-20, D193, D194): once a cycle of at least 28 days with at least 10 entries has finished, a look back in up to six full-screen pages, with one bar per day. Reached from Spends only; no notification.
- **Spends graphs** (BR-21, D195 to D197): a split bar of *Everyday* and *Bills*, a comparison line against the same day last cycle, a detail card per category and a strip. New `fillSoft` colour for the *Everyday* part.
- Words for kept money: "Not spent yet" while a cycle runs, "Left over" once it has finished (D196).

## 2026-11-13

### Added
- **Fix my number** (BR-18, D165 to D168, D181, D190): when the number on Home is wrong, say how much of the month is really left and hisaab adjusts, with a preview that says so honestly.
- **Yearly costs with *Used*** (BR-19): set money aside for a yearly cost and mark it used. *Used* is a fourth entry kind that touches no daily share.
- **The missed-log line** on Home (D171, D172): if a regular habit's usual time has passed with nothing added, Home asks once a day. `suggestion_state` gained `asked_on` (schema v5).
- *Not logged* entries, shown and counted apart from *Spent* (D176).
- **Privacy policy** page and link (GitHub Pages workflow), developer details and Play Store link; GitHub social preview and Play feature graphic.
- Keypad sheets pin their controls with a full-width action key and 56dp keys; the 9-digit cap gets a held ring and a spoken line (D178, D184).
- Many tests across shortcuts, the widget snapshot, *your usual*, Bills and the income sheet.

## 2026-11-12

### Added
- **Home-screen widget, Quick Settings tile and app shortcut** for logging a spend without opening the app (FR-WG, FR-SE-6, D147, D156). The widget has four sizes, uses the hero's paper look and carries a day-by-day snapshot that a midnight job refreshes. *Settings › Shortcuts* adds the widget and the tile.
- Delete with Undo, and better empty states.

### Changed
- Imports use the `hisaab` namespace; added the `material_ui` package (D146).

## 2026-11-10

### Added
- App description, features and screenshots in the README; the licence (`LICENSE`).
- Updated onboarding illustrations.

### Changed
- Kotlin incremental compilation is disabled so builds work across drives on Windows.

## 2026-11-04 to 2026-11-06 — Bills, savings, backup

### Added
- **Bills** (BR-9, D118): a bill sheet in Settings, icons chosen from the name, a due-soon row on Home that opens the bill, and a status stamp on each bill.
- **Savings**: set money aside before its day, put in extra (capped at what is left), shown as *Saved* rows, and *Spent · Saved* side by side in Spends. Ask AI tells the AI what you save. Schema v3.
- **Bills that change, and the card bill** (D123, D127): a changing bill (like electricity) waits for you to enter its amount and is reserved at its estimate; a card bill reminds you to pay and is never counted again.
- **Bill reminders** (D126, D132): an optional notification on the day a changing or card bill is due, asked once, never showing an amount. The first use of `flutter_local_notifications`.
- **Backup and restore** as a JSON file through the system *Save to* and open screens, **Delete everything** behind a hold key (D139, D142), category icon changes.
- TodayBar and HatchKey widgets (hatched bars explained), a pace chart that steps up on bill days.

### Fixed
- A bill comes out of the pool on its day, not out of today's share; an edit that keeps the day never moves the next due date; a changing bill is answered once a month.
- Snackbars last 4 seconds instead of 6; swiped rows and their *Delete* background stay inside the card's rounded shape.

## 2026-10-26 to 2026-10-29 — Foundation

### Added
- **Core:** design tokens and light and dark themes (marigold as the single signal colour, no red or green), Anek Latin and Mukta fonts, `Money` in paise with Indian formatting (`₹1,25,000`, `₹1.25L`), the injected `Clock`, `PeriodCalculator`, logging, `get_it` wiring, SQLite with versioned migrations and seeded categories.
- **Onboarding** and the **Home hero**: how much you can safely spend today, with the Day Blocks (animated, with a trail and fill-in).
- **Add tray**: Add, digits, Next, tile. A layered *Spent | Got* pill, a drawn backspace glyph.
- **Recurring engine** (BR-8): income and bills post on their day, with catch-up exactly once.
- **Spends**: pace chart, *Where it went* with limits, insights (BR-14), *Every entry*.
- **Ask AI** (BR-15): builds a prompt deterministically from three cycles of your data, with goal cards, a live preview and a hand-off through the clipboard, share sheet or ChatGPT link. It is the only data that leaves the device, and only when you trigger it.
- **Your usual** (BR-17): learns when you usually add a category and offers it as one tap. Detection maths in `lib/habits/`.
- Hold-to-delete key, snackbar host, focus rings, etched card decoration, and typography across the app.
- Test suite, feature architecture docs, and accessibility work (contrast, semantics, tap targets, 1.5× and 2.0× text).
