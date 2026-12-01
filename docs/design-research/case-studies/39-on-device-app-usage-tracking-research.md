# 39. On-device app usage tracking: installed apps, screen time, and what hisaab could do with them

> **Outcome (2026-11-27): desk research done. Not approved.** Nothing here changes SPEC, PLAN, UI_DESIGN, DECISIONS or code. Today hisaab asks for no sensitive permission (NFR-2, D231). This study sets out what Android allows, what Google Play allows, what the evidence says, and one small option if the owner still wants to test the idea. It goes to `design-product`.

## Question
The owner asked: many apps look at which apps a user has installed, what the user does in them, and how much screen time they spend. Hisaab could do the same, but keep everything on the phone and inside the app.

This study asks:
1. What can an Android app actually see about other apps, and what does each kind of access cost (permission, Play review, user steps)?
2. Does keeping the data on the phone remove those costs?
3. Is there evidence that screen-time data helps people spend less?
4. What could hisaab do with it, and does that fit "a 5-year-old can use it"?

## Method and what I could not do
- **Desk research only:** Android API references, Google Play policy pages, RBI and DPDP coverage, screen-time app policies, and a few studies. Most results came from search summaries. **I did not open the full policy pages**, so the exact wording needs checking on the live Play Console before anything is built.
- **No device tests.** I did not grant Usage access to a test build or measure battery or accuracy.
- **No user voice.** No hisaab user asked for this, so demand is unknown.
- **Not found:** a Play policy page about `PACKAGE_USAGE_STATS` specifically. I could not confirm whether Play reviews it through the Permissions Declaration Form or only under the User Data policy.

## Findings

### A. What Android lets an app see (confidence: high)

| What you want | How | What the user must do | Play's view |
|---|---|---|---|
| **Which apps are installed: all of them** | `QUERY_ALL_PACKAGES` | Nothing, it's granted at install | **Restricted.** Allowed for launchers, antivirus, file managers and browsers. Finance apps qualify only if their core purpose is regulated transactions (banking, wallets), and only for security. "Selling or sharing" the app list is banned. A budget tracker doesn't qualify. |
| **Whether a few named apps are installed** (Swiggy, Zomato, Blinkit, Amazon, Flipkart…) | `<queries>` in the manifest, listing package names | Nothing | Allowed. This is the narrow route Google recommends. |
| **Screen time per app, opens, last used** | `UsageStatsManager` with `PACKAGE_USAGE_STATS` | Leave the app, find hisaab in **Settings › Special app access › Usage access**, flip a switch. There's no in-app dialog. | Sensitive data under the User Data policy. It needs prominent disclosure and consent, and the app must keep working if the user says no. |
| **What the user does inside another app** (screens, text, what they bought) | `AccessibilityService` only | Turn hisaab on in Accessibility settings, past a strong system warning | **Effectively banned** for a non-accessibility app. Since the 2026 policy update, autonomous use is prohibited and every use needs a declaration. Banking malware uses it, and Android's Advanced Protection mode is reported to block it for non-accessibility tools. |
| **Payment alerts from other apps** (UPI, bank) | `NotificationListenerService` | Turn on Notification access in Settings | Sensitive. It reads every notification, including private chats. |

Details that matter:
- **Usage stats only give time, not behaviour.** You get foreground time, launch events and last-used time per package. You can't see what was looked at or bought. The real-time events API (`queryEvents`) gives start and stop times, but the app has to filter and add them up itself. Google's own issue tracker has reports that `queryUsageStats` returns unpredictable totals.
- **Usage stats also reveal the installed-app list in effect,** because every app that was used shows up by package name. Granting Usage access gives hisaab most of what `QUERY_ALL_PACKAGES` would.
- **Nothing is returned while the phone is locked** (Android 11+).
- **Restricted settings (Android 13–15):** sideloaded apps can't be granted Accessibility, Notification access or (from Android 15) Usage access without an extra *Allow restricted settings* step. Play installs are not affected. Debug builds installed with `adb` count as Play-like installs, so testing works.
- **"Live" detection is costly.** Reacting the moment someone opens Swiggy needs either Accessibility (banned, see above) or frequent polling in the background (battery, Doze limits). Reading usage *after the fact* is cheap: a query when hisaab opens, or once a day.

### B. Keeping it on the phone does not remove the costs (confidence: medium-high)
- **Play reviews the permission, not where the data goes.** Prominent disclosure, the Data safety form and possibly a declaration still apply. The privacy policy (`site/privacy/`, D152) must name the permission (PLAN: "Update it when a permission or data flow changes").
- **Trust in India is the bigger cost.** Predatory loan apps read installed apps, contacts and media, and RBI's digital lending rules (2022, consolidated as the Digital Lending Directions 2025) were written to stop that. A money app that asks for *Usage access* looks like one of those apps, whatever the privacy line says. Hisaab's About line, "Everything stays on this phone", would still be true, but a reviewer or user can't verify it.
- **DPDP Act 2023 / Rules 2025:** consent must be itemised, for a stated purpose, and as easy to withdraw as to give. None of the sources said whether processing that never reaches the developer makes the developer a "data fiduciary". Not resolved. If it applies, the in-context ask plus a Settings switch would cover it.
- **The Ask AI export (D15)** would need a rule: app names and screen time are personal. They should be left out, or shown in the preview and removable.

### C. Does screen-time data help people spend less? (confidence: low)
- **No study found that isolates screen time as the cause of overspending.** The closest work:
  - Digital food ordering: 61% of digital orders were unhealthy, about 3 points more than non-digital orders (USF, *J. Academy of Marketing Science*). This is about choice, not amount.
  - Grocery shoppers using their phones in store spent about 41% more (eye-tracking, 400+ shoppers). This is about in-store distraction, not app time.
  - A study of food and instant-delivery app addiction in young Indian adults (IJIP). I read only the abstract.
  - A German survey (WIK) found most people reported no effect of addictive design on their time or buying.
- **What does help is spend-based messages.** An NYU Stern study (Sung K. Lee) of a bank's money app found overspending messages cut spending the next day, and on Shopping in particular. Hisaab already has this in its spend-based form: the hero sentence and the Daily nudge (BR-22).
- **Products in this space** (Nudge, Hinder, CartPause) *block* shopping apps once a budget is hit. They use iOS Screen Time or Digital Wellbeing-style access. Their claimed savings figures have no cited source.

### D. What hisaab could do with it (my analysis)

| Idea | Needs | Fit with hisaab |
|---|---|---|
| **1. A Spends line:** "6 h on food apps this month · ₹4,200 on Food" | Usage access + `<queries>` list of named apps | Shows two numbers side by side and implies a cause. It can't show the cause, and it's guilt copy (a voice risk for `design-content`). |
| **2. Category hint in Add:** opened Zomato 5 min ago, so Food is suggested | Usage access, one query when Add opens | Could help entry speed, but it can't reorder tiles (non-negotiable). It would have to share or replace the *your usual* pill (D153), which is a big decision. |
| **3. A heads-up when a shopping app opens:** "₹340 left today" | Accessibility (banned) or background polling | No. It breaks Play policy or drains the battery. |
| **4. Block apps once today's share is gone** | Accessibility or device-admin-style control | No. Out of scope (PLAN §2), and Play-hostile. |
| **5. Full installed-app list or "what he does" in apps** | `QUERY_ALL_PACKAGES` / Accessibility | No. Play won't approve it for this app type. |
| **6. Track how people use hisaab itself, on the phone** | No permission | Already partly done (habits, BR-17). Any more needs a stated purpose. |

Each of ideas 1 and 2 adds a trip to a Settings screen, a new disclosure, a new Settings row and a new privacy-policy section. All of that weighs against "a 5-year-old can use it". The data is also wrong for anyone who shops on a laptop, pays cash, or browses Zomato without ordering.

## Recommendation
1. **Don't build broad tracking** (installed-app list, in-app behaviour, live detection). Play policy alone rules it out, and it would put hisaab in the same box as the loan apps RBI regulated.
2. **If the owner wants to test the idea, the smallest version is idea 1:** an opt-in, read-once-a-day summary of time in a fixed list of Indian shopping and food apps, shown in Spends. It would be asked in context, off by default, kept out of Ask AI unless shown in the preview, and removed by *Delete everything*. It would be a Kotlin platform channel with no new Dart dependency, or `app_usage` / `usage_stats` from pub.dev, which needs owner approval (CLAUDE.md).
3. **Before any build, find out if people want it.** Run a one-question test with 5–8 people: show the idea 1 mockup and the Usage access screen, and ask "Would you turn this on?" If most say no, stop there.

## Open questions for the owner
- Did "tracking" mean **other apps** (this study) or **how people use hisaab itself**? The second needs no permission.
- What should the data **do**: show an insight, speed up entry, or warn? Each leads to a different permission.
- Is a new special permission acceptable at all, given D231 ("no permission") and the About line?

## Sources
- [Play: QUERY_ALL_PACKAGES policy](https://support.google.com/googleplay/android-developer/answer/10158779?hl=en)
- [Play: Permissions and APIs that access sensitive information](https://support.google.com/googleplay/android-developer/answer/9888170)
- [Play: AccessibilityService API policy](https://support.google.com/googleplay/android-developer/answer/10964491?hl=en)
- [Android developers: Play policy newsletter, Jan 2026](https://developer.android.com/newsletter/play-monthly/2026/content/january)
- [Android: UsageStatsManager](https://developer.android.com/reference/android/app/usage/UsageStatsManager)
- [Android: declaring package visibility](https://developer.android.com/training/package-visibility/declaring)
- [Google issue tracker 118564471 (usage stats accuracy)](https://issuetracker.google.com/issues/118564471)
- [Android Authority: Android 15 restricted settings](https://androidauthority.com/android-15-restricted-settings-sideloading-3481098)
- [Android Authority: Advanced Protection and accessibility](https://www.androidauthority.com/android-advanced-protection-mode-accessibility-apk-teardown-3640742/)
- [RBI Digital Lending Directions, 2025](https://www.rbi.org.in/Scripts/BS_ViewMasDirections.aspx?id=12848)
- [IAPP: India's digital lending guidelines and data privacy](https://iapp.org/news/a/indias-digital-lending-guidelines-attempts-to-regulate-data-privacy-concerns)
- [The Leaflet: DPDP Rules 2025, a detailed reading](https://theleaflet.in/explainer/indias-new-digital-personal-data-protection-rules-2025-a-detailed-reading)
- [Sensor Tower: ActionDash privacy](https://sensortower.com/actiondash-privacy) and [StayFree privacy](https://sensortower.com/stayfree-privacy)
- [AAU / USF: digital food ordering drives indulgence](https://www.aau.edu/newsroom/digital-food-ordering-drives-increased-indulgence-and)
- [Business Insider India: digital ordering study](https://businessinsider.in/science/research/news/tech-temptations-people-go-for-unhealthier-food-spend-higher-when-ordering-on-digital-devices-study-suggests/amp_articleshow/111989210.cms)
- [IJIP: food and instant delivery app addiction, India](https://ijip.in/wp-content/uploads/2025/01/18.01.252.20241204.pdf)
- [WIK working paper No. 13 (2025)](https://www.wik.org/fileadmin/user_upload/Unternehmen/Veroeffentlichungen/Working_Papers/2025/WIK-Working_paper_No13.pdf)
- [FDIC: Sung K. Lee, overspending messages](https://www.fdic.gov/media/168721)
- [The App Note: can screen-time apps cut shopping spending?](https://www.theappnote.com/blog/can-screen-time-apps-cut-online-shopping-spending)
