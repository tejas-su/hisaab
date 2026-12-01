# 40. Product analytics without a network: how hisaab can learn what to improve

> **Outcome (2026-11-27): desk research done. Not approved.** Nothing here changes SPEC, PLAN, UI_DESIGN, DECISIONS or code. Options 3 and 4 below would need a DECISIONS row and an amendment to NFR-3. Follows case study 39, which covered tracking *other* apps. This one covers how people use **hisaab itself**. It goes to `design-product`.

## Question
The owner asked how hisaab can add tracking and analytics to improve the app, while keeping data on the phone.

The constraints today:
- **NFR-2:** no network permission. The manifest has only `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED`.
- **NFR-3:** "No analytics, no crash reporting that leaves the device, no ads. Logs never contain notes."
- **FR-SE-5:** the About line, "Everything stays on this phone. Nothing leaves unless you share it or back it up."
- **D15:** the only data that leaves the phone is an export the user triggers and previews.
- **`AppLogger` (`lib/core/logging/app_logger.dart`) does nothing in release builds.** So today **the maker learns nothing from real use**, not even errors.

This study asks:
1. What can be learned with no code change at all?
2. What ways are there to learn about in-app behaviour, and what does each cost in privacy, policy and effort?
3. What is worth measuring for hisaab?

## Method and what I could not do
- **Desk research** from Play Console help, Android docs, Firebase and Sentry docs, analytics vendor pages, and opt-in rate reports. Most came through search summaries. Confirm exact wording on the live pages.
- **Not confirmed:**
  - Whether a Dart exception that doesn't kill the process ever shows in Android vitals. I believe it doesn't, because vitals counts process crashes and ANRs, but no source says so.
  - Whether the Play In-App Review API needs the app to hold the INTERNET permission. `in_app_update` added none (D199), and review is likely the same, but this needs a test.
- **No hisaab usage data.** I haven't seen the Play Console for this app.

## Findings

### A. Free today, no code (confidence: high)
- **Play Console statistics** come from Play's servers, so no SDK is needed: installs, uninstalls (*User loss*), returning users, 7-day and 30-day retained installers, acquisition channel, country, device, and store listing conversion.
- **Android vitals** (crashes, ANRs, slow start, slow frames) come from the Android system on devices whose owners opted in to share usage and diagnostics with Google, again with no SDK. Data is kept 90 days in the Console. It only covers Play installs on certified devices.
- **Ratings and reviews**, and the **pre-launch report** for each release.
- **The gap:** none of these show what happens *inside* the app. They can't show where people stop in onboarding, how long an entry takes, or which features go unused. Dart errors that Flutter catches without crashing are also likely invisible (see Method).

### B. Ways to learn about in-app behaviour (confidence: medium-high)

| # | Option | Privacy | Policy and docs | Effort | What you learn |
|---|---|---|---|---|---|
| 1 | **Watch and ask:** 5-person usability tests, a closed test track, a feedback email | Nothing automatic | None | Low | *Why* people struggle, which numbers can't show. Five users find most usability problems in a flow. |
| 2 | **On-device stats only,** never leaving the phone: daily counts and timings in a local table | Data stays on the phone | Play: "collect" means *sent off the device*, so the Data safety form doesn't change. Fits NFR-3 as written. | Low–medium | Nothing, on its own: the maker can't see it. It is only the base for 3. |
| 3 | **2, plus "Send a report":** a Settings › About action that shows the report and opens the share sheet (email to the maker) | User triggered and previewed, the same as Ask AI (D15) | Amend NFR-3 ("…except a report the user previews and sends"). The About line stays true. Sharing goes through the user's own app, so hisaab still has no network. | Medium | Real usage and error counts, from the people who choose to send them. **Few will.** No published typical rate was found. Mozilla called its opt-in data "not enough to be useful"; Go planned for about 1%; one VS Code extension saw about 20%. Ask in context after an error, not as a standing setting. |
| 4 | **Analytics for testers only:** a separate build for a closed test track, with a privacy-first SDK (Aptabase is open source and self-hostable; TelemetryDeck has a pub.dev SDK) | Testers agree when they join | That track's build has INTERNET and a different Data safety answer. The production build is unchanged. A new dependency needs owner approval. | Medium–high (build flavours, a server or a paid plan) | Live funnels and timings from a small, keen group, who aren't typical users |
| 5 | **Privacy-first analytics in production** (Aptabase, TelemetryDeck: no IDs, no cookies) | Anonymous, but it leaves the phone | Breaks NFR-2, NFR-3 and the About line. Data safety becomes "collected". | Medium | Everything, at scale |
| 6 | Firebase Analytics or Crashlytics | Google IDs and device data | Same as 5, plus third-party sharing | Low | Everything |

Notes:
- **Catching Dart errors** needs both `FlutterError.onError` and `PlatformDispatcher.instance.onError`, set before `runApp`. Sentry notes that some layout errors reach `FlutterError.onError` only in debug builds. Options 3 and 4 would record into a small local ring buffer: error *type* and the top frames of the stack, never values (NFR-3).
- **Showing people their own stats** ("You logged 26 of 30 days") is a separate user-facing feature, not maker analytics. Out of scope here.

### C. What is worth measuring (my analysis)
Measure only what maps to hisaab's one question (*how much can I safely spend today?*) and to entry speed. Record counts and durations only. Never amounts, notes, people's names or custom category names.

| Metric | Why | Spec link |
|---|---|---|
| Onboarding finished, and the step where it stopped | Activation | FR-ON |
| Days with at least one entry, per week | The habit the app depends on | BR-17 |
| Time from tapping Add to saving (median, p90) | Entry speed is a non-negotiable | NFR-1, FR-AD |
| Add tray opened then closed with no save | Friction in the main flow | FR-AD |
| Undo rate, and edits made within 1 minute | Wrong tile or wrong amount | FR-AD |
| *your usual* pill shown vs used | Whether D153 earns its place | BR-17 |
| Use of *Fix my number*, Ask AI export, backup, and the nudge switch | Which features are dead weight | FR-SE, D15, BR-22 |
| Dart errors by type, cold-start time | Quality the vitals miss | NFR-1, NFR-3 |

## Recommendation
1. **Now, no code:** read Play Console statistics and vitals each release, and write the baseline (retention, crash-free rate, start time) into `docs/RELEASE.md` checks.
2. **Next, cheapest learning:** a 5-person usability test of onboarding and the Add flow (`design-validation` can plan it). This answers *why*, which no analytics will.
3. **Then, if the owner wants numbers:** option 3. On-device counters from section C, a local error ring buffer, and *Send a report*, previewed, through the share sheet. Hisaab stays offline and the About line stays true. It needs an NFR-3 amendment, a DECISIONS row, copy from `design-content`, the privacy policy updated (D152), and the report cleared by *Delete everything* (BR-16).
4. **Don't** add network analytics to the production app (options 5 and 6). It would break the core privacy promise. Option 4 is only worth it if there is an active closed test group.

## Open questions for the owner
- Is the main need **finding bugs** (errors, slow screens) or **understanding behaviour** (funnels, unused features)? Option 3 serves both, but it is built differently for each.
- Where should reports go: a dedicated email address for hisaab feedback?
- Is a testers-only build with network access (option 4) acceptable, or must every build stay offline?

## Sources
- [Play: Android vitals](https://support.google.com/googleplay/android-developer/answer/7385505?hl=en) and [developer.android.com/vitals](https://developer.android.com/vitals)
- [Play: crashes and ANRs](https://support.google.com/googleplay/android-developer/answer/9859174?hl=en)
- [Play: statistics](https://support.google.com/googleplay/android-developer/answer/139628?hl=en) and [acquisition and retention](https://support.google.com/googleplay/android-developer/answer/6263332)
- [Play: Data safety section ("collect" means sent off the device)](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en)
- [Play In-App Review API](https://developer.android.com/guide/playcore/in-app-review)
- [Firebase: Flutter crash reporting hooks](https://firebase.google.com/docs/crashlytics/flutter/customize-crash-reports) and [Sentry: Flutter troubleshooting](https://docs.sentry.io/platforms/dart/guides/flutter/troubleshooting/)
- [Aptabase](https://github.com/aptabase/aptabase) and [Aptabase for Flutter](https://aptabase.com/for-flutter)
- [TelemetryDeck for Flutter](https://telemetrydeck.com/platforms/flutter/)
- [Russ Cox: opting in to transparent telemetry](https://research.swtch.com/telemetry-opt-in)
- [Go blog: telemetry](https://go.googlesource.com/website/+/master/_content/blog/gotelemetry.md)
- [Mozilla: improve telemetry opt-in](https://m.wiki.mozilla.org/Program_Management/Programs/Telemetry/Improve_Opt-in)
- [Julia discourse: telemetry opt-in](https://discourse.julialang.org/t/pkg-jl-telemetry-should-be-opt-in/42209.md?page=6)
- [Apple: App Store opt-in report](https://developer.apple.com/documentation/analytics-reports/app-store-opt-in.md)
- [Techlore: Organic Maps, offline and no tracking](https://techlore.tech/how-organic-maps-built-an-open-source-offline-first-maps-app-that-doesnt-track-you/)
