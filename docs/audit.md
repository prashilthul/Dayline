# Audit

Repo at `a1338bd`. Scope: the notification path, the store, the widget bridge and the settings wiring. Nothing here is a redesign; every item is a defect or a promise the app does not keep.

Part one is the six problems already agreed, each with a small plan. Part two is what the second pass found, kept as a backlog until it is worth planning.

## Part one: the six

### 1. The expanded notification is blank

`lib/features/notifications/reminder_service.dart:91` passes `BigTextStyleInformation('')` while the quote goes through `body`. Expanded, Android shows the big-text style, which is an empty string. Collapsed it reads fine, so the bug only appears where the user actually stops to read.

**Fix**

- Compute the body once per notification, before `zonedSchedule`: `final body = _body(id);`.
- Pass the same string to `BigTextStyleInformation(body)`.
- Keep `_body` free of ids so the title stays `dayline · HH:MM`.

**Verify:** schedule one with a long quote, expand the shade, read the whole quote.

### 2. A reminder does not open its quote

There is no `onDidReceiveNotificationResponse` in `initialize` (`reminder_service.dart:42`) and no payload on the notification. Tapping opens the app on whatever was last in memory. The announced quote comes from the offline pool (`_body`), so the app may not even have it.

**Fix**

- Attach `payload: quote.id` to every `zonedSchedule` call; the quote is already chosen there.
- In `initialize`, handle the tap and write the id to prefs under `pending_quote`.
- On boot and on resume, prefer `pending_quote` over `quoteFromWidget`, resolve it through history, saved and the offline set, then clear it.
- Handle the cold-start case with `getNotificationAppLaunchDetails`.

**Verify:** tap a reminder with the app closed and with it open; both land on the announced quote.

### 3. Reminders stop after five days

`horizonDays = 5` (`reminder_service.dart:28`) and `apply` only runs at boot, on key save and on a settings change. A week without opening the app is a normal week for this kind of app, and then the reminders are silently gone.

**Fix**

- Raise `horizonDays` to 14. Forty-two pending notifications is well inside Android's limit.
- Reschedule on resume, guarded by a date stamp so it happens at most once a day.
- Keep `cancelAll` first; scheduling is already idempotent.

**Verify:** with the app untouched for a day, the count in settings stays at `perDay × 14`.

### 4. A keystore read can stop the app from starting

`_boot` (`lib/app.dart:80`) awaits `_secrets.readApiKey()` with no guard, and `Secrets.readApiKey` has no fallback. A restored backup or a reset keystore makes the read throw, `_boot` never finishes and the shell never leaves the boot state. The manifest leaves `allowBackup` at its default, so the encrypted blob can travel to a device that cannot decrypt it.

**Fix**

- Catch `PlatformException` in `readApiKey` and return null, with one `debugPrint`.
- Wrap `_boot` in `try/catch` so a failure still ends with `_booted = true`.
- Set `android:allowBackup="false"` on the application, plus `dataExtractionRules` for API 31+ if backups are ever wanted back.

**Verify:** clear the app's keystore entries with `adb` or reinstall over a restored backup; the app opens on onboarding instead of a blank frame.

### 5. An exact-alarm permission nothing uses

The manifest asks for `SCHEDULE_EXACT_ALARM`; every schedule uses `AndroidScheduleMode.inexactAllowWhileIdle` (`reminder_service.dart:94`).

**Fix**

- Remove the `<uses-permission>` line.
- Leave the inexact mode as is; the app chose it deliberately.

**Verify:** `flutter build apk --debug` merges cleanly, and the settings still schedule.

### 6. The reminder window has no tests

The 28 tests cover parsing, plan arithmetic, onboarding and the reading surface. The scheduling path, the store's widget sync and the boot sequence have none, which is where items 1 to 5 live.

**Fix**

- Pull the window logic out of `apply` into `static List<DateTime> windowFor(ReminderPlan plan, DateTime from)`.
- Test counts, ordering, the window edges and a plan with `perDay = 0`.
- Introduce a small `WidgetBridge` interface for the four `HomeWidget` calls so `quoteFromWidget` can be tested without a platform.

**Verify:** the new tests fail against today's code for the id collision in item 17.

### Order

1, 2 and 17 together, since all three are the same scheduling loop. Then 18, 3 and 19, which all rewrite the horizon. Then 4, 5, 6. Each is its own commit.

## Part two: found on the second pass

| # | Where | What | Why it matters |
| --- | --- | --- | --- |
| 7 | `settings_screen.dart:159` | The "match the app" switch writes `followApp`, which nothing reads | A visible control that does nothing |
| 8 | `app.dart:315`, `store.dart:214` | Toggling "show the author" never pushes to the widget; `refreshWidget` exists for this and is never called | The switch looks broken until the next quote arrives |
| 9 | `reminder_service.dart:132`, `prefs.dart:16` | `WidgetMirror`, `Prefs.reminders`, `Prefs.widget` and `Prefs.raw` are all unused; Kotlin reads `widget_pool` from `store.dart` | Dead code kept alive by a stale plan |
| 10 | `quote_service.dart:31` | `lastFailure` is set and never read | A rejected key or an exhausted quota looks like a working offline app |
| 11 | `chrome.dart:135` | `reminderPill` promises a time even when notifications are blocked or disabled | The pill advertises something the OS will not deliver |
| 12 | withdrawn | I had this wrong: `TZDateTime.from` keeps the instant, so the schedule is unaffected | See 21 for the part that is real |
| 13 | `settings.dart:24` | "Off" is stored as `perDay = 0` | Turning reminders off erases the chosen cadence; the stepper then reads 0 under a minimum of 1 |
| 14 | `dayline_widget.xml:54` | The card's only button is 30dp tall | Under the 48dp touch target; TalkBack focuses the container, not the action |
| 15 | `lib/app.dart` | Nothing handles the system back gesture | Back from saved or settings exits the app instead of returning to today |
| 16 | `components.dart:260` | `DaylineSwitch` is a 48×28 target and its 56dp row is not tappable | Changing a setting needs a precise hit on a small pill |
| 17 | `reminder_service.dart:77` | Every scheduled id starts at `idFloor = 4100`, so the first reminder of every day is id 4100 | Android replaces a pending notification with the same id, so a long horizon collapses to the first day and `cancelAll` stops matching what is pending |
| 18 | `reminder_service.dart:104` | `_window` walks seven days but keeps only five | Two days of the roll are computed and thrown away, which is where the horizon shrink stayed invisible |
| 19 | `reminder_service.dart:75` | The horizon is counted from the current time, not from midnight | A reader who opens the app at 22:00 loses the next morning's reminders until they open it again |
| 20 | `flutter_local_notifications` | The bundled `ScheduledNotificationBootReceiver` is not `directBootAware` | Alarms are lost if the device is rebooted while locked and never unlocked; the reboot sweep never runs |
| 21 | `reminder_service.dart:37` | If the timezone lookup fails, notification *text* is built from a UTC clock | `_title` would print the wrong hour even where the system converts the instant correctly |

Item 17 is the most serious of these: at `perDay = 3` over five days the app schedules fifteen different alarms that share five ids, so the last one scheduled for each id wins and the earlier days silently disappear. It also sets a trap for item 3, since widening the horizon without fixing the ids makes the collision worse.

Item 21 corrects something I had wrong in part two. `TZDateTime.from` converts an instant rather than reinterpreting the wall clock, and the Android side schedules by epoch millis, so a UTC fallback cannot shift *when* a reminder fires. Only its label would be wrong.

Items 7, 8 and 9 are the same shape: a control or a class left over from an earlier plan, still visible, still doing nothing. They are worth one cleanup commit rather than three, and 7 and 8 need a decision first: wire them or remove them.

Item 10 is a product decision as much as a defect. The app quietly downgrades to the bundled set, which is honest behaviour, but the reader is never told why the quote stopped matching the topic. A single line in the existing reminder pill would be enough, and it adds no control.

Item 21 also weakens the timezone row above: `flutter_local_notifications` stores the schedule as an instant, so the UTC fallback mislabels notifications rather than misfiring them. Worth fixing, smaller than it looked.

Two of the rows in part two came out narrower than their one-liners suggest. Tapping the label of a `GroupRow` does nothing only where no `onTap` is passed, and none of the settings rows pass one, so the hit area is the switch alone. The visible pill does not promise a time the OS will not deliver when the count was checked at boot, but it does keep promising one after the user revokes the permission, since nothing rechecks on resume.

Item 13 needs a data migration: `perDay` stays the cadence, `enabled` becomes its own field, and an old JSON with `perDay = 0` decodes as disabled.

## What landed

Items 1 to 5, 7 to 11 and 13 to 19 are fixed, each as its own commit. Item 6
has tests for the scheduling window and for the store; the widget bridge is
still tested only through its callers. Item 12 is withdrawn. Item 20 is a
defect in the plugin's receiver rather than in this app, so it stays
documented instead of patched around.

- 1, 2 and 17 share one loop: ids advance with the slot, the expanded view
  carries the quote, and the payload is the quote, adopted on tap and on
  launch.
- 3, 18 and 19 share one window: it begins at the local midnight and reaches
  fourteen days, and the app tops it up when it comes back.
- 4 and 5: the keystore read degrades, boot has a floor, backups are off, and
  the exact-alarm permission is gone.
- 7 and 8: the inert switch is removed and the author toggle refreshes the
  widget at once.
- 9 and 10: the mirror and the unused keys are gone; the last fetch failure
  is printed where the key status already was.
- 11: returning to the app rechecks the permission, so the pill cannot
  outlive it.
- 13: off is a flag, so the chosen cadence survives it.
- 14, 15 and 16: the widget action is a 48dp target, back returns to today,
  and a switch row answers the whole row.
- 21: a notification prints the local hour it was rolled for, even if the
  timezone lookup failed.
