# Peal — task board

Resume here after an interruption. Read **Locked decisions**, then take the
first unchecked task. Every phase ends with a commit, so `git log` is the
authoritative record; this file is the map.

## Locked decisions

| Thing | Value |
|---|---|
| App name | Peal |
| applicationId | `com.zierch.peal` |
| Platform | Android only, Flutter 3.47.9, JDK 17 at `~/development/jdk` |
| SDK | `~/development/android-sdk` (`ANDROID_SDK_ROOT`) |
| UI language | English throughout |
| Data | local only, sqflite, no backend, no login |
| Reminder surface | sound + vibration + snooze only |
| Repeat rules | once, daily, weekly, interval |
| Palette light | bg `#F6F5F2`, card `#FFFFFF`, ink `#17171A`, accent `#C2410C` |
| Palette dark | bg `#0F1115`, card `#171A20`, ink `#F3F4F6`, accent `#F97316` |
| Design source | `~/craft-out/peal-mockup.figcraft`, rebuilt by `~/tools/figcraft/build_reminder_mockup.py` |

## Environment

```sh
export PATH="$HOME/development/flutter/bin:$HOME/development/jdk/bin:$PATH"
export ANDROID_SDK_ROOT="$HOME/development/android-sdk"
cd ~/projects/peal
```

## Phases

### 1. Scaffold — done

- [x] `flutter create --org com.zierch --project-name peal --platforms android`
- [x] deps: flutter_local_notifications, timezone, sqflite, path, shared_preferences
- [x] label `Peal`
- [x] commit `chore: scaffold flutter android project`

### 2. Model + DB — done

- [x] `lib/model.dart` — `Reminder`, `RepeatRule`, toMap/fromMap
- [x] `lib/db.dart` — open, insert, all, enabled, byId, update, setEnabled, delete
- [x] `test/db_test.dart` — 8 cases against sqflite_common_ffi, `flutter test` green
- [x] commit `feat: reminder model and local db`

### 3. Screens — code written, tests running

- [x] `lib/theme.dart` — `AppColors` ThemeExtension, light + dark `ThemeData`
- [x] `lib/widgets.dart` — `ReminderCard`, `PealToggle`, `SectionLabel`,
      `SettingRow`, `GroupCard`, time/repeat label helpers
- [x] `lib/home_page.dart` — grid, filter chips (All/Today/Weekly/Off), FAB, settings
- [x] `lib/edit_page.dart` — title, note, time picker, repeat segments, day picker,
      interval stepper, sound row, vibration, snooze, delete
- [x] `lib/settings_page.dart` + `BatteryGuidePage` — guide works, defaults come in phase 5
- [x] `lib/main.dart` — opens the db, `themeMode: ThemeMode.system`
- [ ] screen tests — **deliberately skipped**: a `testWidgets` body runs inside
      `FakeAsync`, so sqflite_common_ffi's real isolate I/O never completes and
      the test hangs. Plain `test` + ffi works (see `db_test.dart`). Add
      `tester.runAsync` tests, or a repository interface, only when a screen
      test earns its keep
- [x] commit `feat: home and edit screens`

### 4. Notifications — the risky phase

- [x] `android/app/build.gradle.kts`: desugaring enabled +
      `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`
      (done early: the build would not assemble without it)
- [x] `lib/notifications.dart` — channel, `zonedSchedule`, cancel, snooze action
- [x] AndroidManifest: `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`,
      `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `ScheduledNotificationBootReceiver`,
      `ScheduledNotificationReceiver`, `ActionBroadcastReceiver`
- [x] exact alarm with `inexactAllowWhileIdle` fallback when the grant is missing
- [x] `test/notifications_test.dart` — the three id ranges never collide
- [x] `flutter build apk --debug` succeeds
- [x] commit `feat: notification channel and exact scheduling`

### 5. Settings + guide — done

- [x] `lib/prefs.dart` — `shared_preferences`: default vibration, default snooze,
      `battery_guide_seen`
- [x] `lib/battery_guide.dart` — one `GuideSteps` widget behind three doors:
      the first-launch dialog, the guide page, and the settings row
- [x] first launch shows the dialog once (`addPostFrameCallback`, non-dismissible)
- [x] settings page: guide, test notification, defaults for new reminders
- [x] exact-alarm permission is no longer requested on launch (it threw the user
      into system Settings and Back landed on the launcher); the guide asks for it
- [x] copy fix: "once" no longer claims it turns itself off
- [x] commit `feat: battery guide and settings defaults`

### 6. Polish — code done, device checks pending

- [x] bundle Inter (variable font, `assets/fonts/Inter-Variable.ttf` + `OFL.txt`);
      `ThemeData(fontFamily: 'Inter')` and the text theme both set it
- [x] empty state, disabled-state dimming, delete with confirm
- [x] `flutter build apk --release --split-per-abi` → arm64 18.4 MB
- [x] **font verified on the device** — heading/body/caption weights are visibly
      distinct, so the variable font maps `FontWeight` onto the `wght` axis
- [x] first-launch guide dialog verified: appears once, cannot be dismissed by
      tapping outside, does not return after `force-stop` + relaunch
- [x] **exact-alarm banner** — Android accepts an inexact alarm silently and may
      fire it up to an hour late. `HomePage` checks `canScheduleExact()` on every
      load and shows "Alarms may be late" when the grant is missing, linking to
      the guide page that holds the request button. Verified the full loop:
      banner shown (window=+1h0m0s0ms) → grant → banner gone, alarm back to
      `window=0 exactAllowReason=permission`
- [ ] release signing: still Flutter's default **debug keystore**. Fine for
      sideloading, not for Play. A real keystore is permanent and cannot be
      recreated — generate it only when publishing
- [ ] verify on the Redmi: reboot reschedule, hours in Doze

Note: uninstalling the app clears the `SCHEDULE_EXACT_ALARM` grant on Android 14
(the appop is package-level, not data-level — `pm clear` keeps it, `uninstall`
does not). That is exactly the case the banner exists for.

## Known traps

- HyperOS kills background apps. Without Autostart + no battery restriction the
  alarm silently dies. Step 5 of the guide exists for this; test on the device,
  not just in the emulator.
- `flutter_local_notifications` 23.x needs compileSdk 37 and desugaring.
  **Pinned to `^22.0.0` on purpose**: 23.x demands SDK platform 37, and the
  sdkmanager installs it as `platforms/android-37.0` (ApiLevel `37.0`), which
  Gradle cannot resolve as hash `android-37`. That folder was deleted; revisit
  when AGP learns the new minor-version naming, or install with a newer cmdline-tools.
- Debug APK builds with `ANDROID_SDK_ROOT=~/development/android-sdk`; the WSL SDK
  has platforms 35, 36 and build-tools 36.0.0, no cmdline-tools.
- **Android 8+ puts sound and vibration on the channel, not the notification.**
  That is why there are two channels (`peal_reminders`, `peal_reminders_quiet`)
  and the per-reminder vibration toggle picks one. A custom sound needs a third
  channel with its own id; an existing channel's sound can never be changed.
- **Interval reminders are not truly recurring.** `zonedSchedule` has no
  "every N minutes" match, so `sync` pre-schedules 24 one-shots. If the app is
  never opened for longer than 24 × interval the reminder stops. Raise
  `_intervalMax` or move to a receiver-driven chain if that matters.
- **Snooze runs in a background isolate.** No database, no device timezone
  there, so the payload carries the reminder settings and the snooze is computed
  in UTC. Do not add database reads to `notificationTapBackground`.
- A reminder's alarms are cancelled and re-created on every home-screen load.
  That keeps the table authoritative; a pending snooze survives because snoozes
  use their own id range and are only cancelled when their reminder is deleted.
- `_` prefix a `State` field only when it is reassigned; the analyzer in this
  project treats unused private members as errors.

## Verified on the device (Redmi Note 14 Pro+, 2026-12-02)

- installs and runs; dark theme follows the system
- reminder saved, card renders, `dumpsys alarm` shows `RTC_WAKEUP` with
  `window=0 exactAllowReason=permission`
- test notification fired **while the screen was off** and showed on the lock
  screen with Snooze and Done
- Snooze scheduled a one-shot 10 minutes out and left the original 07:00 alarm
  untouched; channel `peal_reminders`, `importance=5`, `category=reminder`

Still unverified: rescheduling after a reboot (needs a reboot), and behaviour
after hours in Doze.

## Not doing (deliberately)

Sync, accounts, widgets, tags, search across notes, iOS. Add when asked.