# Logging a visit

[Feature index](README.md) · [App flow diagram](../../README.md#app-flow-diagram)

An agent submits a shop visit without waiting for a network connection. Success means the photo and visit have been saved on the phone; upload success is separate.

## Code to read

- [VisitForm](../../lib/ui/visit_form.dart): local controllers, validation, picker actions, saving/error state.
- [AppController.save](../../lib/app_controller.dart): UUID creation, permanent photo copy, record insert, refresh, and sync trigger.
- [Visit](../../lib/data/visit.dart): immutable value used by the UI and sync service.
- [Today's screen](../../lib/ui/today_screen.dart): opens the form and shows the saved snackbar when the form returns `true`.

## Current behavior

| Input | Rule |
| --- | --- |
| Shop name | Required after trimming; at most 100 characters |
| Outcome | Required; Order taken, Follow-up needed, or Shop closed |
| Note | Optional; trimmed on save; at most 500 characters |
| Photo | One required camera/gallery image |

The form keeps fields mounted in a `SingleChildScrollView` and `Column`. This matters because required fields must still participate in validation after scrolling. Form text, selected outcome, and selected photo are temporary screen state.

`_save()` validates first and disables repeated saves while awaiting the controller. Back navigation is blocked while saving. `AppController.save()` creates one UUID, flushes a permanent photo copy, and awaits the ObjectBox insert. It then cleans up recovered-photo state, refreshes visits, and starts sync without waiting for upload success. The form closes only after the controller returns successfully.

## Failure and durability rules

- Validation errors keep the form open.
- A photo or record write failure keeps entered form values and displays a storage error. Do not convert an upload failure into a failed local save.
- An interrupted save before confirmation is not promised to be a submitted visit. Unsaved text is not restored after process termination.
- Photo creation and the database insert are separate operations. A crash between them can leave an orphan file; never show success before the insert finishes or delete a potentially committed photo as error cleanup.
- Recovered-photo cleanup is best effort and must not make a committed save appear to fail.

## Extending this feature

For a new field, update `Visit`, `VisitRecord`, both mapping methods, form input/validation, controller construction, and the card if it displays that field. Follow the [schema-change steps](offline-storage.md#changing-the-schema). Give existing records a compatible default where required. For a new outcome, consider how already saved strings will display; do not rewrite historical outcomes implicitly.

Keep widget keys such as `shopName`, `outcome`, `note`, `gallery`, and `saveVisit` stable or update tests together. Put shared state in the controller; `setState` is used only for local form interaction.

## Checks

- [Widget test](../../test/widget_test.dart): empty list → form and required-field validation after scrolling.
- [Controller test](../../test/app_controller_test.dart): loading completion and a permanent photo copy that survives removal of the picker source.
- [Device integration test](../../integration_test/visit_flow_test.dart): submit a photo visit with unavailable service, reopen storage, then sync.
- When changing validation or error handling, test the changed boundary and verify that a failed save retains the form.

Related: [photos](photos.md), [offline storage](offline-storage.md), [sync](sync-and-retry.md).
