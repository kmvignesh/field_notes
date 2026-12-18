# Today's visits

[Feature index](README.md)

The home screen displays visits saved on the phone and makes local saving visibly distinct from upload completion. It is the first of the app's two screens.

## Code to read

- [TodayScreen, VisitCard, SummaryTile, EmptyVisits](../../lib/ui/today_screen.dart): list, counts, cards, actions, and lifecycle observation.
- [AppController and AppState](../../lib/app_controller.dart): loading/error state, immutable visit list, refreshes, and active upload ID.
- [VisitRepository.all](../../lib/data/visit_repository.dart): ordering before display filtering.

## Data and state

The repository returns all visits ordered by creation time descending, then UUID descending. The screen filters that list with the phone's current local date. The **Visits today** count uses that filtered list; **Waiting to sync** counts pending records from all dates. Older queued work remains eligible for sync even though it is absent from today's list.

| Card label | Condition, in precedence order |
| --- | --- |
| Synced | `visit.synced` is true |
| Syncing | Controller's `uploadingId` equals the visit UUID |
| Retry scheduled | Not synced/uploading and `attempts > 0` |
| Pending | Not synced/uploading and no failed attempts |

Every card represents a locally saved visit. The thumbnail is resolved from a relative permanent filename; a missing image shows a fallback instead of crashing. A missing thumbnail is not automatically repaired by retrying upload.

The controller starts with `loading: true` and publishes non-loading state after reading disk. On read errors it preserves its current visit list and exposes an error with a retry action. Do not treat a read error as an empty database or recreate the store to hide an error.

## Actions and lifecycle

- **Log a visit** opens `VisitForm`; a successful return shows the local-save snackbar.
- Pull-to-refresh reloads local visits and requests forced sync. The retry button also forces sync; it is disabled during an active upload.
- The demo service switch controls the local stub. Turning it on requests forced sync. Its setting is not persisted across app launches.
- On resume, `TodayScreen` enables foreground work and requests refresh/sync. Other lifecycle states pause new timer-triggered work. An existing upload may finish.
- The foreground timer detects a local date change and refreshes so the list rolls over at midnight.
- Android recovered-photo state offers an action to finish logging a visit.

## Extending and checking

For display-only changes, edit the screen/card and keep persistence rules in the repository/controller. For a history screen or new filters, explicitly decide whether counters describe the filter or the entire queue; do not narrow the sync queue to today's visible records.

Use the [widget test](../../test/widget_test.dart) for empty state and navigation, and the [integration test](../../integration_test/visit_flow_test.dart) for card status changes. For changes to dates, sorting, counts, or errors, add a focused test for the changed case. Check a small screen, long shop/note text, scrolling, and readable status text alongside icons. Integration tests scroll the status into view on smaller Android screens.

Related: [logging](logging-visits.md), [sync](sync-and-retry.md).
