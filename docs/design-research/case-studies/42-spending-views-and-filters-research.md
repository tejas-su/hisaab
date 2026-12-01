# 42. Spending views and filters: choosing the time, the category and the comparison, and whether hisaab needs a dashboard

> **Outcome (2026-11-27): desk research. Not approved.** No SPEC, PLAN, UI_DESIGN, DECISIONS, mockup or code change. Implications go to `design-product`. Two options below touch decided rules: option A changes FR-SP-4 AC-R2 ("no row is open to start"), and option E changes FR-AI-2's period segments (D76). `docs/DECISIONS.md` wins until a new row changes it.

## Question
The owner asked: "Research dashboards and graphs: how can we show, and give the user control over showing and filtering things visually: by category, monthly, weekly, yearly or anything, per category, etc."

Case studies 35 and 36 decided **what** Spends shows (D195): the pace chart, the split card, *Where it went* with rows that open, insights and the months strip. This study covers what they left out, which is **user control over the view**:
- time grain and range (week, month, year, custom);
- category filtering and drill-down;
- one category over time;
- comparing periods;
- whether a "dashboard" fits at all.

## What hisaab already gives the user to control
| Control | Where | What it changes |
|---|---|---|
| `‹ October ›` | Spends header (FR-SP-1) | The whole page, one **pay cycle** at a time (weekly cycles for weekly pay, D52) |
| Open a row | *Where it went* (FR-SP-4 AC-R2) | One category: its change since the cycle before, its 3 biggest entries, *See Food entries* |
| Pick a month, then *Open* | Months strip (FR-SP-8) | Reads one of the last 5 or 6 cycles, then opens it |
| *All* plus category chips | Every entry (FR-SP-6) | Filters the list; there is no search (D113) |
| Period segments | Ask AI (FR-AI-2) | The shown cycle, or the last 3 |
| Tap the hero | Home (BR-6a) | *Today* or *This week* (Monday weeks) |

**Counting taps today.** "How much did I spend on Food in each of the last 6 months?" costs about **11 taps** and needs memory: Spends (1), open Food (1), then ‹ and open Food again for each of 5 earlier cycles (10), assuming a row closes when the cycle changes (AC-R2 says no row is open to start). Food for one cycle as a list costs 3: Spends, *See all*, Food chip.

## Method
**Desk and competitive research**, because nothing here can be ranked with users until there is something to show them, and hisaab has no telemetry to mine. I read help pages, community threads, changelogs and papers where the fetch tool could reach them, and used search summaries for the rest, marked **[summary]**. Evidence is split into what people **did** (task performance, real events they report) and what they **said** (requests, reviews). No apps were installed and no screens were seen. Mobbin needs a login (`sources.md`), so how any control *looks* is unverified. Tap counts for other apps are **my count from the help page's steps**, not measured.

**What this study cannot say.** Most apps with rich controls are US, UK or EU and bank-linked. The Indian apps found (Paytm, Jupiter, Fi, CRED) publish marketing posts and community threads, not help pages that show screens. Nothing was tested with Hindi- or English-speaking, low-end-phone, UPI-first users.

## 1. How other apps let people choose the view

### 1.1 Time grain and range
| App | Control | Range offered | Evidence |
|---|---|---|---|
| **Apple Card** (Wallet) | *Week, Month, Year* buttons; swipe right for earlier periods; a message under the total compares with the period before | W / M / Y | [Apple Support](https://support.apple.com/en-us/102329), fetched |
| **Emma** | Tap the date at the top of Analytics, pick *Weekly, Monthly, Quarterly, Yearly* or *Custom*; swipe right for earlier | W / M / Q / Y / custom | [Emma help](https://help.emma-app.com/en/article/what-can-i-do-in-the-analytics-section-of-emma-1xbctpk/) fetched (thin); period list **[summary]** |
| **Money Lover** | Time range on each report's details screen | Day, Week, Month, Quarter, Year, All, custom | [Money Lover help](https://moneylover.zendesk.com/hc/en-us/articles/34533897137177) **[summary]** |
| **Money Manager** (Realbyte) | Stats tab, a *Monthly* drop-down that also holds *Weekly, Annually, Period*, then *List* or *Trend*; ‹ › moves between months | W / M / Y / custom period | [Stats tab help](https://help.realbyteapps.com/hc/en-us/articles/360042842734-Stats-tab) **[summary]**; the two Realbyte articles disagree on the menu |
| **YNAB** | Reflect tab › Spending Breakdown › tap the month or *Preset*; *Custom* on the web only | Month, presets, custom on web | [Spending Breakdown `.md`](https://support.ynab.com/en_us/spending-breakdown-H1H7YxmD0.md), fetched |
| **Wallet** (BudgetBakers) | Swipe up for a date-range bar on Records or Statistics, scroll it, or set a custom range | Any | Help **[summary]** ([filtering article](https://support.budgetbakers.com/hc/en-us/articles/7076754432146)) |
| **Cashew** | Long-press the home pie chart to change its period; later a period drop-down on *All Spending*; a "custom period" setting per widget | Any repeating period | [Changelog source](https://raw.githubusercontent.com/jameskokoska/Cashew/main/budget/lib/widgets/showChangelog.dart), fetched (first 100k characters) |
| **Monzo Trends** | Weekly bars inside a month with a dashed rolling average (2021); the reset day can be any day of the month, with a weekend rule if it is payday | Month, custom start day | [Trends launch thread](https://community.monzo.com/t/introducing-graphs-on-trends/125166) and [payday help](https://monzo.com/help/budgeting-overdrafts-savings/how-to-set-payday), fetched |
| **Copilot** | *Monthly Metrics* or *Yearly Metrics*; tap the chart for the year's total and average a month | M / Y | [Categories tab help](https://help.copilot.money/en/articles/9504513-categories-tab-overview), fetched |
| **Monarch** | Reports on the **web only**; daily, weekly, monthly, quarterly, yearly and all-time views | Any | [Using Reports](https://help.monarch.com/hc/en-us/articles/21846787088916-Using-Reports) **[summary]** (403 before) |
| **Paytm** Spend Summary | Monthly only; "switch between months to compare" | Month | [Paytm blog, Aug 2026](https://paytm.com/blog/payments/paytm-spend-summary-upi-expense-tracker/), marketing |
| **Jupiter** | Monthly insights, weekly added later; a user says category filters exist "only for every month" | M, then W | [Jupiter community](https://community.jupiter.money/t/revamped-spends-tracking-on-jupiter/43196) **[summary]** for the weekly post |

**Finding A (medium).** Feature-rich apps converge on a short list of grains (week, month, year, sometimes quarter) in a segmented control or a drop-down, plus a swipe or ‹ › to step back. A **custom range is the most requested and the most often missing**: Emma had none in 2020, YNAB keeps it on the web, Monarch keeps all reports on the web, and Jupiter users asked for it. The Indian mass-market apps found (Paytm, Jupiter) are **month-first** and add little else.

### 1.2 Category drill-down and one category over time
| App | Tap a category gives | One category over time | Evidence |
|---|---|---|---|
| YNAB | Its transactions (mobile); on the web, Spending Trends' bars drill group › category › transactions | Trends on the web | [Breakdown `.md`](https://support.ynab.com/en_us/spending-breakdown-H1H7YxmD0.md), [Trends `.md`](https://support.ynab.com/en_us/spending-trends-H1inlhzAc.md), fetched |
| Paytm | "All payments grouped under it" | Switch months | [Paytm blog](https://paytm.com/blog/payments/paytm-introduces-automatic-spend-categorization-and-monthly-spend-summary-for-smarter-expense-tracking) |
| Money Manager | Its total; then a line chart (*Trend*) | Yes, from the row | Help **[summary]** |
| Money Lover | A detailed report, with a daily average | Yes | Help **[summary]** |
| Revolut | Its transactions for the period; a drop-down switches to merchant or country | Unknown | [Revolut help](https://help.revolut.com/en-AU/help/app-features/budgeting-and-analytics/how-can-i-see-a-spending-breakdown-by-category-or-merchant-or-country/) **[summary]**; help pages return 403 |
| Copilot | A detail view; the help page doesn't say if it has history | Requested on the roadmap | Help fetched; [roadmap post](https://roadmap.copilot.money/feature-requests/p/see-category-spending-on-a-yearly-basis) failed TLS, **[summary]** |
| Jupiter (2023) | **Only the amount**, not the transactions | Asked for | [Community](https://community.jupiter.money/t/revamped-spends-tracking-on-jupiter/43196), fetched |
| Apple Card | Not documented from the summary; categories are found through Search | No | [Apple Support](https://support.apple.com/en-us/102329) |
| Cashew | Select categories and compare them on a budget's history page | Yes | Changelog, v3.2.0 |

**What people asked for (said):**
- **Emma, 2019–2021:** category spending over "variable time range"; tap a bar to see its transactions; and "monthly views don't work for annual payments", so the user keeps a spreadsheet. Staff: "we don't have custom periods" (Feb 2020) ([thread](https://community.emma-app.com/t/analytics-by-category-over-time-periods/1193)).
- **Jupiter, Feb 2023:** after a donut replaced horizontal lines, users asked to see the transactions behind a slice, a graph over time for one category, and a pie-or-graph switch. One said tapping slices was slow to respond ([thread](https://community.jupiter.money/t/revamped-spends-tracking-on-jupiter/43196)).
- **Jupiter, Feb 2024:** the Money tab's category view only went back to last month. Staff replied that 12 months of bars existed in another view and that they were "working on making this discovery easier" ([thread](https://community.jupiter.money/t/category-based-transactions-tracking-previous-months-more-than-2-months/50018)).
- **Simplifi:** a thread titled "Seeing Month to Month spending for a particular category" (only the title was readable, [link](https://community.simplifimoney.com/discussion/comment/62844)).
- **Splitwise:** reviewers want to tap a pie slice to see its expenses, and one couldn't tell whether totals were the group's or their own share (App Store reviews, **[summary]**).

**Finding B (high that it is expected, medium that it matters).** Tapping a category to see its entries is near universal, and its absence draws complaints (Jupiter, Splitwise). **One category across several periods** is the most repeated request after custom ranges, in five apps on two continents. All of it is *said*, from forum posters, who are heavier users than most.

### 1.3 Comparing periods
- **A message:** Apple Card ("how much more or less" than the period before). hisaab already does this (FR-SP-3a, principle 93).
- **A reference line:** Monzo's rolling average, dashed ([thread](https://community.monzo.com/t/introducing-graphs-on-trends/125166)); Spendee's previous month in grey (case study 36, **[summary]**).
- **Side by side:** hisaab's months strip (FR-SP-8); Copilot's yearly chart with an average a month.
- **Asked for, not found shipped:** comparing a custom range with the one before, by category (Emma request, **[summary]**).

### 1.4 Dashboards and saved views
- **Wallet:** the home page is a set of cards the user adds and removes, each with its own filters ([help](https://support.budgetbakers.com/hc/en-us/articles/7150077480850-Add-or-Modify-Dashboard-Cards-Widgets), **[summary]**). A 2018 post introduced it as six meters for the last 30 days, each opening its Statistics section ([BudgetBakers blog](https://budgetbakers.com/5-ways-wallet-now-makes-financial-data-useful/), **[summary]**). Reviewers call it clean, and one said it was "a little bit complicated for me" ([SuperMoney](https://www.supermoney.com/reviews/budgetbakers), **[summary]**).
- **Monarch:** saved reports remember chart type, grouping, filters and timeframe; a user reports that a saved category filter misses a category added later ([Monarch what's new](https://www.monarch.com/blog/saved-reports-and-more), Reddit comment via **[summary]**, low).
- **Toshl:** filters set once apply "pretty much everywhere, in all the graphs" of the web app ([Toshl blog](https://toshl.com/blog/filtering-your-financial-data-and-making-needles-easier-to-find-than-haystacks-web-app/), **[summary]**).
- **Cashew:** "Search filters on transactions page stored in memory unless cleared"; "All spending filter stored in memory unless cleared" (changelog v4.8.9).
- **Fi:** its Analysers have "extensive filters" because a full report could backfire: "There's only so much that can be focused on at a time" ([Fi guide, 2024](https://fi.money/guides/tech-speak-at-Fi/cant-figure-out-where-you-spent-hop-on-to-fi), fetched; no screens).

**Finding C (medium-low).** On phones, the apps found keep a **fixed, guided summary** and push building, saving and custom ranges to the web (YNAB, Monarch, Toshl) or to paid tiers (Monzo Trends, Wallet's advanced reports). Saved and sticky filters bring their own errors: views that silently miss new data, or a filter still on that the user forgot.

## 2. What backfired
1. **Periods that don't match pay corrupt the summary (did, reported).** Monzo's summary ran on fixed dates. When salary arrived early, it counted against the month before: a user said his summary made it look as if he had saved a lot and overspent every budget, when neither was true, and that past reports were now wrong (paraphrased by the fetch tool). Staff: "we won't solve this [with] a quick fix" (Nov 2019, [thread](https://community.monzo.com/t/getting-paid-early-is-destroying-my-budgets-summary/85966)). The "Set Start of Month" thread runs to at least 8 pages ([page 1](https://community.monzo.com/t/set-start-of-month/1144)). hisaab already avoids this: cycles start on payday, and a changed payday bridges its cycle (D140).
2. **Period edges are where the bugs live (did).** Cashew's changelog has repeated fixes at period edges: "Fixed past budget periods, if the 31 of the month it fails to show certain past periods, such as Feb"; "Fixed past budgets if the day of the month was towards the end"; "Fixed custom weekly period length calculation". Each extra grain is another set of edges to test.
3. **Controls behind a gesture only.** Cashew put the home chart's period behind a long press, and later added a visible drop-down on another page (changelog v5.0.0 and v5.1.1). Swift Charts' default range selection on iOS is a **two-finger tap** ([WWDC23 session 10037](https://developer.apple.com/videos/play/wwdc2023/10037/)). Neither can be found by looking.
4. **A view that lives somewhere else isn't found (said, staff confirmed).** Jupiter's 12-month bars existed, but a user looking from the category view couldn't find them (above).
5. **A donut that answers less than the bars it replaced (said).** Jupiter's donut showed category amounts but not their transactions, and was slow to tap. Case study 35 already rejected donuts.
6. **"Difficult to Navigate UI"** is the top theme for Money Manager on a third-party feedback aggregator (30 days to 26 Nov 2026, [unitq](https://unitq.com/unitq-scorecards/moneymanager); method unknown, low confidence). Money Manager has the most tabs and period options of the apps here.

## 3. Evidence on patterns

### 3.1 Overview first, then filter, then details
Shneiderman's mantra is "overview first, zoom and filter, then details on demand", with seven tasks: overview, zoom, filter, details on demand, relate, history, extract ([Shneiderman 1996, UMD](https://drum.lib.umd.edu/items/155a868e-fb83-4115-9899-9187ea8c0498), **[summary]** of the abstract). It is a **design guideline, not a tested result**: Craft and Cairns reviewed the papers citing it and called for empirical validation ([Craft & Cairns 2005](https://www-users.york.ac.uk/~pc530/pubs/craft_cairns.pdf), abstract via **[summary]**). It was written for expert exploration tools. Spends already follows it: the page is the overview, ‹ › and an open row zoom and filter, and the 3 biggest entries are details on demand. What is missing is *relate*, comparing one category across cycles.

### 3.2 Dashboards are for acting at a glance, not for exploring
NN/g: dashboards give "at-a-glance information on which users can act quickly", serve "communicating critical information", and their goal is not to "facilitate exploration". Length and 2D position are the strongest cues; avoid pies and donuts "most of the time"; colour "should not be used to communicate information about quantitative values" ([Laubheimer, NN/g 2017](https://www.nngroup.com/articles/dashboards-preattentive/), fetched). For hisaab, Home is the dashboard (one number to act on), and Spends is a guided report. A configurable "dashboard" would turn a page for acting into one for exploring.

### 3.3 Filters: instant when it's fast, and always show what is applied
NN/g recommends **batch** filtering (with an Apply button) on mobile **because page loads are slow**; interactive filtering suits exploring users and results that come back in under a second ([Sherwin, NN/g 2016](https://www.nngroup.com/articles/applying-filters/), fetched). hisaab's data is local, so the slowness premise doesn't hold and a chip can apply on tap. The UK DWP design system warns that on mobile "the action of filtering being applied is not prominent" when results are off-screen, and Baymard reports that without an overview of applied filters, mobile users must open the filter panel to remove one ([DWP design notes](https://design-system.dwp.gov.uk/research/filters/design-notes), [Baymard](https://baymard.com/blog/how-to-design-applied-filters), both **[summary]**).

### 3.4 Apple HIG: keep the chart simple; never require interaction for the main message
From [Charts](https://developer.apple.com/design/human-interface-guidelines/charts.md) and [Charting data](https://developer.apple.com/design/human-interface-guidelines/charting-data.md), both fetched:
- "Let people interact with the data when it makes sense, but don't require interaction to reveal critical information." Stocks lets people choose the period ("one day, three months, or five years") and drag an indicator for a value.
- "Consider expanding the hit target to include the entire plot area, letting people scrub across the area."
- "Keep a chart simple, letting people choose when they want additional details… consider giving people a way to reveal it gradually."
- "Not every collection of data needs to be displayed in a chart… consider… a list or table."
- "Maintain continuity among multiple charts that use the same data": Health's small trend charts open into an expanded chart in the same style.
- "Help people notice important changes in a chart", by more than animation, so VoiceOver users and people with animations off also know.
- For keyboard and switch access: give "a logical and predictable path", or let focus move "among subsets of values".

### 3.5 Comparing side by side beats flipping one chart (did)
In a phone-only experiment with 96 crowdworkers, people using **small multiples** finished 7 of 9 trend tasks faster than people using **animation**, with similar accuracy except on two tasks, and slightly less confidence ([Brehmer et al., TVCG 2019](https://arxiv.org/pdf/1907.03919), **[summary]**). Animation is not the same as a period selector, but both make people hold the previous view in memory. That is my inference, not the paper's claim. The months strip is already a small-multiple design. **Confidence: medium-low** (crowdworkers, trend tasks, no money).

### 3.6 Shallow beats deep for people with less schooling (did)
In Bangalore, non-literate participants did better with a **multi-page list** than a **four-level hierarchy** on a search task, in both time and accuracy ([Medhi et al., INTERACT 2013](https://hal.archives-ouvertes.fr/hal-01501766), abstract). Among 60 low-income participants in India, literacy and Raven's scores predicted how well people navigated UI hierarchies, "even when the UI is text-free" ([Medhi et al., CHI 2013](https://www.microsoft.com/en-us/research/?p=164235), abstract via **[summary]**). **Confidence: medium** that every extra level costs this audience. The tasks were not money tasks.

### 3.7 Chart accessibility: structure, summary, and a table people already know (did)
- **Zong et al. 2022:** 13 blind and low-vision screen-reader users. Structured navigation (summary › legend › values, by arrow keys) helped them find patterns faster than a data table, but **the table got the top ease-of-use marks**, likely because it was familiar ([MIT News](https://news.mit.edu/2022/data-visualization-accessible-blind-0602), fetched).
- **Apple:** Swift Charts gives Audio Graphs and one element per mark by default; label each mark when the values are the purpose (Health's steps), or summarise ranges when the shape is the purpose (Maps' elevation). Avoid subjective words such as "rapidly"; say "June 6", not "6/6" (HIG Charts, above).
- **Android:** a view drawn on a Canvas "may not work well with TalkBack" unless it exposes virtual nodes, through `AccessibilityNodeInfo` and `ExploreByTouchHelper` ([Android TV custom views](https://developer.android.com/training/tv/accessibility/custom-views), **[summary]**; the page is TV-focused). In Flutter the equivalent is `CustomPainter.semanticsBuilder`, which returns nodes for parts of the picture; it returns null by default, so a painter is silent unless it opts in ([Flutter API](https://api.flutter.dev/flutter/rendering/CustomPainter/semanticsBuilder.html), fetched).
- hisaab already follows the summary-plus-nodes model: the months strip is one button per month and the pace chart has a sentence (FR-SP-3, FR-SP-8).

### 3.8 What "week", "month" and "year" mean in hisaab
- **Month** is a pay cycle (D52), such as 25 Oct to 24 Nov. Monzo's thread (§2) shows what goes wrong when a view's month and the pay month differ.
- **Week** is Monday to Sunday on Home (SPEC Q2). Weeks don't nest in a monthly cycle: a 31-day cycle holds 4 whole weeks and parts of 1 or 2 more. A weekly grain on Spends would therefore have part-weeks at both ends, which no other app's help page addresses.
- **Year** can be three different things:
  - the **last 12 cycles**, which matches every other number in the app;
  - the **calendar year**;
  - **India's financial year, 1 April to 31 March**, which the Income-tax Act, 2025 makes the single "tax year" ([Income Tax Department](https://www.incometaxindia.gov.in/w/section-3-258), **[summary]**).

  A cycle that starts on 25 March straddles the FY. No evidence was found that users of any tracker want an FY view; one roundup mentions FY export for accountants ([Moneyview](https://moneyview.in/loan-insights/best-money-management-apps-in-india), **[summary]**).

## 4. Synthesis
| Observation | Did or said | Source quality | Insight |
|---|---|---|---|
| Early pay broke Monzo's fixed-date summary and its past reports | Did (reported events) | Community thread, staff reply | The time grain must be the one the money runs on |
| Cashew fixed period-edge bugs again and again | Did | Changelog | Each grain is another set of edges to get right |
| People ask for one category across months in 5 apps | Said | Forums, reviews | The first missing *relate* view is category over time |
| Tapping a category for its entries is near universal; absence draws complaints | Did (shipped) and said | Help pages, forums | Keep entries one tap from a category |
| Custom ranges, saved reports and builders sit on the web or in paid tiers | Did (shipped) | Help pages | Phones get guided views |
| Jupiter's 12-month view existed but wasn't found | Said; staff agreed | Forum | A view in another place is a missing view |
| Small multiples beat animation on phones | Did | One experiment, n = 96 | Compare side by side, not by flipping |
| Lists beat hierarchies for non-literate users in India | Did | Two studies | Keep drill-downs shallow |
| A data table is rated easiest by screen-reader users | Did and said | One study, n = 13 | Every chart needs a list form people know |

## 5. Transferable patterns, ranked for hisaab
Each is a *proposal*, judged against CLAUDE.md's limits. None has been tested with users.

| # | Pattern | Source | What hisaab would do | Fit risk |
|---|---|---|---|---|
| 1 | **One grain: the pay cycle, stepped with ‹ ›** | Monzo's early-pay thread; Cashew's edge fixes; D52 | Keep Spends on cycles. No W/M/Y switch. Weeks stay on Home | Low |
| 2 | **Category over time, inside the row that is already open** | Emma, Jupiter, Simplifi, Copilot requests; HIG continuity; Brehmer | The open row (AC-R2) gains a small strip: "Food in the last 5 months", one slot per cycle, same painter and read-out as FR-SP-8 | Medium: row height, 1.5× text, TalkBack per slot |
| 3 | **Entries one tap from any category mark** | YNAB, Paytm, Revolut; Jupiter and Splitwise complaints | Already built (*See Food entries*). Any new category view links the same way | None |
| 4 | **Compare side by side, not by flipping** | Brehmer et al. 2019; the months strip | Prefer a strip of cycles over a "compare with" picker | Low |
| 5 | **Every chart has a list form** | Zong et al.; HIG "a list or table"; principle 92 | The rows already are the list for *Where it went*, and the strip becomes rows at 1.5×. Any new chart does the same | Low |
| 6 | **Instant chips with the applied state in the title** | NN/g (the premise for batch is slowness); DWP; Baymard | Every entry already filters on tap; make the title say "Food in October", so the filter shows where the eye is | Low |
| 7 | **Whole-plot scrubbing with a read-out line** | HIG; Monzo's press-and-hold bar; Cashew's scrubbing haptic | Only where each mark is a target too (the strip's slots). Never the only way to a value | Medium: gesture conflicts with page scroll |
| 8 | **The year as a table of 12 cycles, not a chart** | Copilot's yearly totals and average a month; principle 92 | A later page with one row per category: total over 12 cycles and a month on average. Year = the last 12 cycles | Medium-high: empty in year one, more computation |
| 9 | **The open question goes to Ask AI** | Ask Google Pay and Fi focus on questions; YNAB, Monarch put custom work on the web | "How much on Food since April?" is a question, not a view. Ask AI could send 12 cycles | Medium: changes FR-AI-2 and D76; longer preview |

## 6. Patterns to avoid
1. **A W/M/Y segmented control or a custom date-range picker on Spends.** It creates a second calendar that disagrees with the cycle the daily number runs on (the Monzo failure), multiplies edge cases (Cashew) and adds a setting-like choice the 5-year-old bar rejects.
2. **A configurable dashboard, saved views or pinned reports.** On phones the apps found don't do it, or keep it on the web. Saved filters silently miss new categories (Monarch report, low). It conflicts with fixed positions (D13) and zero-config (D4).
3. **Controls behind a gesture only** (long press, two-finger tap, swipe with no button).
4. **A multi-select category filter with an Apply button.** Batch exists for slow networks; hisaab has none.
5. **One chart with a line per category.** It needs a hue per line, which is banned (no category colours, principles 37 to 39), and it needs a legend.
6. **Donuts that open on tap.** Already rejected (case study 35); Jupiter's users found it slower and shallower than the bars it replaced.
7. **The same view in two places, or a view only reachable from somewhere unrelated** (Jupiter's 12-month bars).
8. **Red, green or traffic-light bars for over and under** (Copilot's categories). Banned (D9); hisaab uses hatch and words.
9. **Drill-downs more than two levels below Spends.** Every extra level costs most for the audience hisaab is built for (Medhi et al.).

## 7. Options: where control could live in hisaab
Effort: S under a day of build, M a few days, L a week or more. Effort is my reading of the docs and the file names under `lib/spends/presentation/widgets/` (`months_strip_card.dart`, `month_bar_painter.dart`, `category_detail_panel.dart`, `openable_spend_row.dart`); I did not read the code.

| Option | What changes | Taps to "Food, last 5 months" | Effort | Risk | Touches |
|---|---|---|---|---|---|
| **A. Keep the row open across cycles** | When a row is open and the user steps ‹ ›, the same category stays open in the new cycle | 7 (Spends, open Food, ‹ ×5), and the user remembers 6 figures | S | Low build risk; a mode the user may not expect | FR-SP-4 AC-R2 ("no row is open to start") |
| **B. A category strip in the open row** | Under the 3 biggest entries: "Food in the last 5 months" with a slot per cycle (spent in `ink`, no saved cap, no money-in line), a read-out "August: ₹8,600", and one sentence: "Food: ₹9,840 so far, about ₹8,600 a month before." Shown when 2 or more finished cycles have Food. Tapping a slot reads it; *Open* is not offered (the page's cycle stays) | 2 | M | Row grows tall; 1.5× text needs the strip's row form; TalkBack one button per slot; counts *your part* only (BR-25, paid for others) | FR-SP-4 AC-R2, BR-21 (a per-category window), mockup 46 |
| **C. A category page** | The open row gets *Food over time ›*, a pushed page with a strip of up to 12 cycles and the picked cycle's Food entries | 3 | L | A new screen; overlaps Every entry; a third level | New FR, routes |
| **D. A year table** | The months strip gets *See 12 months ›*: a page with one row per category (total over 12 cycles, a month on average) under a 12-slot strip. Year = last 12 cycles | 3 (for a year total, not per month) | L | Empty for new users; 12 cycles × categories on open needs a timing check; people may read "year" as calendar or FY | New FR; BR-21 window |
| **E. Ask AI: a 12-cycle segment** | FR-AI-2 gains "Last 12" beside the shown cycle and the last 3. Open questions ("since April?") go to the user's AI | Spends, Ask AI, segment, Copy: 4, then the AI | S–M | Longer preview and prompt; data leaves only as the user's own export | FR-AI-2, D76, BR-15 |
| **F. Weeks on Spends** | A week-by-week list inside the cycle | n/a | M | Part-weeks at both ends; repeats Home's *This week* | BR-6a, FR-SP |
| **G. A dashboard builder, saved views, custom range** | Cards the user adds, filters that persist, a date-range picker | n/a | L+ | Breaks D4, D13 and the one-grain rule | Rejected |

## 8. Recommendation (for `design-product`; not approved)
1. **First: B, a category strip in the open row.** It answers the most repeated request (one category over time) in 2 taps instead of 11. It lives where the user is already looking (no Jupiter-style lost view), reuses the strip's painter, read-out and row form (HIG continuity), compares side by side (Brehmer), and adds no level, no setting and no colour. Before building: a mockup, then a 5-person blind read (§9).
2. **With it or soon after: E, Ask AI's 12-cycle segment.** It is the honest answer to "anything" (any range, any category, a calendar or financial year) without building a query interface. It keeps data leaving only as the user's own previewed export. It needs a DECISIONS row against D76.
3. **If B fails the blind read: A**, which is the cheapest fallback but leaves the comparison in the user's memory.
4. **Later, only if the diary (§9) shows yearly questions: D as a table**, with year meaning the last 12 cycles. FY stays out of the UI unless users ask; Ask AI can be told "April to March".
5. **Don't build:** F (weeks on Spends) and G (dashboard builder, saved views, custom range picker). C only if B proves too cramped at 1.5× text.

**Conflicts to log if the owner goes ahead:** FR-SP-4 AC-R2 (B grows the open row; A changes its start state); BR-21 (a per-category window); FR-AI-2 and D76 (E). Paid for others (BR-25, this branch): every category figure must be *your part*, or a Splitwise-style "whose total is this?" question appears.

## 9. Validation plan (cheapest first)
1. **Mom Test interviews, 5 people** (UPI-first, mixed Hindi and English, low-end Android): "Tell me about the last time you wanted to know how much went on one thing over a few months. What did you do?" Never "would you use a yearly view?". **Done when** we know whether the question is per-category, per-total or per-year, and what "year" means to them.
2. **Blind read of a B mockup, 5 people:** show the open Food row cold. Tasks:
   - "How much on Food in August?"
   - "Is Food going up or down?"
   - "What does the empty slot mean?"

   Record success, time and errors, then a SEQ after each task. Run once at 1.0× and once at 1.5× text, plus one TalkBack user if one can be recruited.
3. **Diary, 2 weeks across a payday, 5 people:** each time they look back at money, they note what they wanted to know and the period they meant. Read by hand; no telemetry.

## 10. Open questions for the owner
1. When you say "by category, monthly, weekly, yearly", what is the one question you most want answered: one category over months, a year's total, or weeks inside the month?
2. What does "year" mean for hisaab: the last 12 pay cycles, the calendar year, or April to March (tax)?
3. Is Home's *This week* enough for weeks, or do you want weeks on Spends despite the part-weeks?
4. May a *Where it went* row grow a small strip (option B), or should it stay at 3 entries?
5. May Ask AI send 12 cycles (option E)? The preview gets longer.
6. Should an open row stay open when you step to another cycle (option A)?
7. Can the 5-person blind read run before any build?

## Gaps and sources not read
- **Not reachable:** Revolut help (403); Copilot's roadmap (TLS handshake failure); Paytm's "filter spends by category" post (404); Monarch, Realbyte, BudgetBakers and Money Lover help (search summaries only, as in earlier studies); the Simplifi thread (title only); Spendee's help (none found); Shneiderman's and Craft & Cairns' full papers (abstracts only); Brehmer et al. (summary only).
- **Not found:** an official PhonePe personal spend view; any Google Pay India spend view beyond *Ask Google Pay* (the help page found describes a weekly "You spent" list, likely for the US app, **[summary]**); axio's views (marketing only); CRED's current smart statements (a 2018 review only); any study of period selectors (segmented control against drop-down against swipe) for comprehension; any evidence of demand for an FY view; any Indian research on graph or filter use.
- **Not seen:** pixels for any competitor's control. Tap counts are from help-page steps.
