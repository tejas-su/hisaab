# Security hardening checklist

hisaab• keeps everything on the phone, uses no network and has no accounts. So the risks are limited to:

- Bad data coming in through a restore file.
- Data staying behind after a wipe.
- A plugin quietly adding network access or exported components.

This checklist covers those. Tick an item when its change and its test land, and link the decision row if one was added.

Reviewed 2026-12-02 against `main` (`a3255dd`).

## To do

### 1. Restore: treat the file as untrusted input

A restore is the only way outside data gets into the database, and it skips every check the screens make.

- [ ] **Cap the file size before reading.** `lib/backup/data/platform/backup_files.dart` calls `readAsBytes()` with no limit, and `BackupJsonMapper.decode` then decodes it whole. Picking a large video by mistake can crash the app (out of memory). Refuse anything over a few MB with the existing `NotABackupFailure` message.
  - Verify: a test feeds an oversized file and gets the not-a-backup failure without decoding it.
- [ ] **Check restored values against the same limits as the screens.** The DB `CHECK`s stop amounts of zero or below, and notes over 80 characters. Nothing stops amounts above the 9-digit cap, so an edited or corrupt file could overflow totals or break `MoneyFormatter`. Check the amount cap, real dates, and valid category and recurring ids when the scratch database is loaded.
  - Verify: tests for an amount over the cap, a negative amount, an impossible date and a dangling category id. Each one is refused with `BrokenBackupFailure`, and the current data is untouched.

### 2. Delete everything: leave no copy behind

- [ ] **Clear the widget's snapshot on wipe.** `DeleteEverything` (`lib/backup/domain/usecase/delete_everything.dart`) wipes the database, including the restore snapshot, and cancels reminders and nudges. It's not yet confirmed that the home-screen widget's saved snapshot (`SnapshotStore`, `hisaab.widget` prefs) is cleared. If the widget still shows yesterday's amounts after a wipe, that's a leak.
  - Verify: a test runs *Delete everything* and then checks that the published snapshot is the set-up state, not the old numbers.
- [ ] **List every place data is stored**, and confirm the wipe covers each one: the database, the widget prefs, scheduled notifications, and any temp or cache files from backup and restore.

### 3. Prove "no network" in every release

- [ ] **Check the merged manifest's permissions.** Our manifest doesn't ask for internet access, but plugins (`in_app_update`, `file_picker`, notifications) can add it when the manifest is merged. Before each release, run `aapt dump permissions` (or `apkanalyzer manifest permissions`) on the release build and confirm `INTERNET` isn't there.
  - Verify: the step is added to `docs/RELEASE.md`'s pre-launch checks. The Play data-safety answers depend on it.
- [ ] **Check exported components the same way.** Only `MainActivity`, `HisaabWidgetProvider` and `AddSpendTileService` should be exported.

### 4. Links stay read-only

- [ ] **Write down the rule that a `hisaab://` link never saves anything.** `MainActivity` has to be exported, so any app can send it `hisaab://add`, `home`, `setup` or `afford`. Today those links only open a screen. Add a DECISIONS row and a line in `.claude/rules/dart-core.md`, so that a future "quick add from a link" feature can't save data without a tap.
  - Verify: `LaunchAction.parse` tests refuse unknown hosts, paths and query strings. Most of these already exist; add any that are missing.

### 5. Ask AI export

- [ ] **Confirm the preview shows everything that gets sent.** `ChatGptLink` puts the prompt in `?q=`, which ends up in browser history and ChatGPT's server logs, not just the chat. That's acceptable because the user sees and approves it. Make sure notes or names never appear in the prompt unless the preview shows them too.
  - Verify: a `PromptBuilder` test checks that the previewed text and the sent text are the same.

### 6. Dependencies

- [ ] **Keep `pubspec.lock` committed**, and upgrade plugins one at a time.
- [ ] **After any plugin upgrade, diff the merged manifest** for new permissions, services, receivers or providers. This is how an offline app ends up with network access without anyone noticing.

## Already done

| Hardening | Where |
|---|---|
| Auto Backup and device-to-device transfer off | `android/app/src/main/AndroidManifest.xml`, `res/xml/data_extraction_rules.xml` (D139) |
| Recent-apps preview hidden on API 33+ | `MainActivity.kt`, `setRecentsScreenshotEnabled(false)` |
| Notifications show no amounts and are `private` on the lock screen | `android_bill_reminders.dart`, `android_nudges.dart` |
| Widget and alarm intents are immutable | `LaunchIntents.kt`, `Midnight.kt` (`FLAG_IMMUTABLE`) |
| Widget snapshot in private prefs | `SnapshotStore.kt` (`MODE_PRIVATE`) |
| No logging in release; never log notes | `lib/core/logging/app_logger.dart` |
| No SQL injection: all values go through `whereArgs` | `lib/**/data/datasource/` |
| Bill-reminder links parsed strictly | `BillReminderTap.parse` |
| R8 shrinking on release | `android/app/build.gradle.kts` |
| Signing secrets kept out of reach | `.claude/hooks/guard-secrets.sh`, D159, D161 |

## Decided not to do

The first three rows are recorded as D254 in [DECISIONS.md](../DECISIONS.md).

| Not doing | Why | Look again if |
|---|---|---|
| Encrypted database (SQLCipher) | The app sandbox and Android's own storage encryption already protect it. The key would have to live on the phone, so an attacker who can reach the data can reach the key too. It would cost several MB per ABI, slow down cheap phones and need a migration. A lost key means all data is lost | We ever store data outside the app sandbox |
| Password on the backup file | A lost password makes the backup useless, and our users write passwords in diaries or hand them to helpers (case study 23 #10, principle 77). The app tells users the file has no password | Backups become automatic or scheduled, or we add cloud sync |
| In-app lock | It adds a step to every entry, it doesn't hide the widget or tile, and a separate PIN can be forgotten and lock the user out. Phone makers (Xiaomi, Samsung, Vivo, Oppo, Realme) and Android 15's *Private space* already offer an app lock | Users ask for one. Then use the phone's own unlock (`BiometricPrompt` with device credential), keep it off by default, and add a way to hide the widget's amount. It needs `local_auth`, so ask first |
| `--obfuscate`, root or emulator detection, certificate pinning | There are no secrets in the code and no network to protect | We ever add a server |
| `FLAG_SECURE` | It would block users from taking screenshots. Hiding the recent-apps preview covers the real risk | — |
