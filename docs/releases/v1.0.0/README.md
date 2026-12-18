# Field Note v1.0.0

The first release of **Field Note**, an offline shop-visit logger for field agents. Record each stop, attach a photo, and keep visits saved on your phone when there is no signal.

## Download

[**Download the Android APK**](https://github.com/kmvignesh/field_notes/releases/download/v1.0.0/fieldnotes.apk) · [SHA-256 checksum](https://github.com/kmvignesh/field_notes/releases/download/v1.0.0/fieldnotes.apk.sha256)

| Release detail | Value |
| --- | --- |
| App name | Field Note |
| Version | 1.0.0 (build 1) |
| Minimum Android | Android 7.0 / API 24 |
| APK | Universal; ARM64, ARM32, and x86-64 |
| Application ID | `com.example.field_notes` |
| Download size | Approximately 55 MiB |

## Features

- **Log a visit:** shop name, outcome, optional note, and one required shop-front photo from the camera or gallery.
- **See today's visits:** thumbnails, outcomes, notes, visit counts, and sync status.
- **Save offline:** ObjectBox stores visit records; permanent private app storage holds photos. Both survive normal app restarts.
- **Track uploads:** Pending, Syncing, Retry scheduled, and Synced labels distinguish local saving from upload completion.
- **Retry automatically:** failed uploads use increasing delays while the app is open and resume when reopened. Manual retry is available.
- **Review without a server:** a demo service switch makes upload failure and recovery reproducible.

## Install

1. Download `fieldnotes.apk` from this release on your Android device.
2. Open the APK from your browser or Downloads folder.
3. If Android asks, allow installation from that browser/file manager, then install.
4. Open **Field Note**. No login, server setup, or API key is required.

The APK is signed with the project's release key. An existing installation with the same application ID needs the same signing certificate for an in-place update. This version has a different application ID from the earlier prototype, so it installs separately and does not import that prototype's visits/photos. Keep the old app installed if you need its data.

## Try the offline flow

1. Turn **Demo sync service** off.
2. Tap **Log a visit**, enter a shop name, choose an outcome, add a photo, and save.
3. Confirm **Saved locally** and the pending/retry status.
4. Close and reopen the app. The visit and photo remain. The demo service defaults to available on launch, so upload may complete automatically when its retry time arrives.
5. Turn the service on or tap **Retry pending visits** to see **Synced**.

The endpoint is a **local stub**, independent of the real network. Airplane mode verifies local saving; use the service switch to simulate an upload failure. A Synced label in this demo does not mean the visit has been backed up to a remote server.

## Current limits

- Automatic retry runs while open and when reopened; there is no sync scheduler for a fully closed app.
- Unsubmitted form text is not restored after process termination.
- Photos and visits are local. Uninstalling the app or clearing app data removes them.
- No login, editing/deletion, history screen, location tracking, or real backend is included.
- Physical-camera capture still needs real-device verification. Automated device tests use a fixture picker.
- This release provides an Android APK. The Flutter source also supports iOS; no installable iOS release is attached.

## Verification

- Release APK built with lint enabled using Flutter 3.50.3, Dart 3.14.3, JDK 17, and Android Gradle Plugin 9.3.2.
- APK metadata confirms **Field Note** and **`com.example.field_notes`**.
- APK signature and 16 KiB ZIP/native-library alignment checks passed.
- Flutter analysis is clean; seven unit/widget tests passed. The refreshed iOS integration test covers saving a photo visit, reopening its ObjectBox store, and retrying successfully.

## Verify your download

Download both release assets into the same directory, then run on macOS/Linux:

```sh
shasum -a 256 -c fieldnotes.apk.sha256
```

Expected SHA-256:

```text
e639bb8c6a8700c40d27272d7083b6cd32d29acfd4475c63da0edb38e383baa3
```

## Source and documentation

- [Source code and setup](https://github.com/kmvignesh/field_notes#readme)
- [Feature guides for contributors and agents](https://github.com/kmvignesh/field_notes/tree/main/docs/features)
- [App walkthrough](https://github.com/kmvignesh/field_notes/blob/main/docs/demo.mp4)
