# Sync and retry

[Feature index](README.md)

Uploads operate on already saved visits. A failed upload changes retry metadata but must not remove a visit or its photo. This is a custom queue and stub endpoint, not ObjectBox Sync.

## Code to read

- [SyncService, VisitEndpoint, StubEndpoint](../../lib/sync/sync_service.dart): queue worker, endpoint contract, backoff, and injectable clock.
- [AppController](../../lib/app_controller.dart): service creation, refresh callback, foreground timer, manual sync, and stub availability control.
- [TodayScreen](../../lib/ui/today_screen.dart): resume handling and visible upload controls/statuses.
- [VisitRepository](../../lib/data/visit_repository.dart): durable queue queries and atomic metadata updates.

## Queue processing

`sync(force: false)` returns the existing `_running` future if a worker is active. Otherwise `_drain()` reads a snapshot of pending visits, oldest first, from all dates. Work added after that snapshot is picked up by a later trigger. Overlapping triggers do not create another worker; a forced call during an active run joins that run and does not upgrade its original force setting.

For each record, skip it until `nextRetryAt` unless forced. Set `uploadingId`, refresh UI, and await `endpoint.upload(visit)`. On acceptance, commit `synced: true` and clear `nextRetryAt`. On endpoint failure, increment the failed-attempt count and persist a new retry time, then continue with the remaining queue. Finally clear transient upload state and refresh UI.

A database failure is surfaced through the controller. In particular, a failed local success update must not be mistaken for a rejected upload: the server might already have accepted it. Stable UUIDs and endpoint deduplication make the later retry safe. The retry timestamp and attempts are persistent; `uploadingId` is not.

| Failed attempt | Delay |
| --- | --- |
| 1 | 5 seconds |
| 2 | 10 seconds |
| 3 | 20 seconds |
| 4 | 40 seconds |
| 5 | 80 seconds |
| 6 | 160 seconds |
| 7 onward | 300 seconds |

The service accepts a clock function so tests advance time without sleeping through backoff. UI polling and actual scheduling can make a retry occur later than its due timestamp.

## Triggers and endpoint behavior

- Initial controller setup refreshes local data and requests sync.
- A one-second timer requests sync while the controller is active. Resume also requests refresh/sync. New automatic work pauses outside the resumed state; in-flight work may finish. There is no terminated-app scheduler.
- Saving a visit requests sync without blocking local confirmation on upload.
- Manual retry, pull-to-refresh, and enabling the demo service request forced sync.
- The stub waits about 800 ms, checks its availability flag, and optionally reads photo bytes through the controller's injected callback. A missing/empty photo can therefore cause an upload failure.
- Accepted UUIDs are kept in an in-memory set. Stub availability defaults to true each launch. The stub is independent of actual radio/network state and provides no remote backup or persistent server deduplication.

## Replacing the stub

Implement `VisitEndpoint.upload(Visit)` with timeout/error handling and a server contract that persistently deduplicates using `Visit.id`, including the photo. Return successfully only after the full visit/photo upload is accepted. Resolve the relative photo through an injected PhotoStore/file reader; do not send the filename alone as if the server can read the phone's filesystem.

The service is already typed to `VisitEndpoint`, but `endpointProvider` is currently `Provider<StubEndpoint>` and `AppController.setService()` reads the stub's `available` field. A real transport change must adapt that provider and remove or isolate demo-specific controls. Also decide authentication, permanent validation errors, retry classification, and cancellation; currently every endpoint exception is retried.

## Checks

[Sync tests](../../test/sync_service_test.dart) verify failure → persisted backoff after reopening → success, skipping synced records, overlapping triggers sharing a worker, manual force, queue continuation, duplicate UUID protection, and the delay cap. [Device integration](../../integration_test/visit_flow_test.dart) saves with the service unavailable, recreates app state/reopens the store, and enables the service to verify success.

For retry changes, retain an injectable clock and add tests for the changed timing/error case. For a transport change, simulate acceptance followed by local update failure and verify that a retry keeps the same UUID. Add transport-specific tests; the stub test cannot establish real network behavior.

Related: [storage](offline-storage.md), [status labels](todays-visits.md), [photos](photos.md).
