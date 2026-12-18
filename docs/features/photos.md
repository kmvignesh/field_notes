# Shop-front photos

[Feature index](README.md)

Every submitted visit requires one image. Camera/gallery output may live in temporary platform storage, so the app copies the image before acknowledging the visit.

## Code to read

- [VisitForm._pick / _save](../../lib/ui/visit_form.dart): camera/gallery selection, preview, validation, and save state.
- [PhotoStore](../../lib/data/photo_store.dart): permanent filenames, flushed writes, and Android interrupted-picker recovery.
- [AppController.save](../../lib/app_controller.dart): orders the photo write before the ObjectBox commit and handles recovery cleanup.
- [main()](../../lib/main.dart): calls recovery before normal rendering and passes a recovery warning to the home screen.
- [Info.plist](../../ios/Runner/Info.plist): camera and photo-library usage descriptions.

## Selection and persistence

The normal app uses `image_picker` with camera/gallery sources, a maximum requested width/height of 1600, image quality 80, and `requestFullMetadata: false`. Picker cancellation preserves any previous selection. Picker errors show a form error and allow retry; saving is disabled during selection and saving.

`PhotoStore.persist()` writes the selected bytes into app support `photos/`, using the visit UUID and source extension (default `.jpg`), with `flush: true`. ObjectBox stores only this relative filename. Resolve it through `PhotoStore.file()` each time, because an iOS app container's absolute path can change.

The current design retains photos after sync. Do not delete a picker source before its permanent copy succeeds or delete permanent files merely because an upload fails. A failed database insert can leave an orphan photo; automatic orphan cleanup is not implemented.

## Android recovery

`PhotoStore.recover()` calls `retrieveLostData()` on Android at startup. A recovered image is copied to `recovered.jpg`; if no new result exists, an existing recovery file is reused. The filename is a recovery convention, not a conversion of its encoded bytes. The home screen offers a recovery action and the form reads the recovered image as its initial selection.

After a successful save, the controller clears recovery state and attempts to delete that recovery copy. Cleanup failure is ignored to avoid reporting a failed save after commit. A recovered photo does not restore unsaved shop/outcome/note text, and a recovery error is displayed rather than deleting stored visits.

## Extending and checking

If adding multiple photos, change the model/mappings, permanent-file ownership, form validation, card layout, upload contract, and recovery behavior together. For compression or cleanup, define when a file is safe to replace/delete and test interruption boundaries. Do not overwrite UUID-owned files belonging to another committed visit.

- [Controller test](../../test/app_controller_test.dart): selected bytes survive removal of the source file.
- [Device integration test](../../integration_test/visit_flow_test.dart): fixture image is copied and its path survives reopening storage. The picker is injected, so this does not prove native picker or permission behavior.
- For native changes, verify picker cancellation, denied permission, unavailable camera, image preview, save/reopen, and missing-file fallback. Use JPEG/PNG gallery fixtures on the iOS simulator; verify physical capture on actual phones.

The README records the current physical-device verification limits. Do not claim camera capture is tested based on the fixture-picker test.

Related: [logging](logging-visits.md), [offline storage](offline-storage.md), [endpoint photo reads](sync-and-retry.md).
