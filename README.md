# Field Note — offline shop visits

A small Flutter app for field agents. Log a shop visit with an outcome, a note, and a shop-front photo. Visits are committed to ObjectBox on the phone before the app confirms a save. Upload failures never remove the local visit or photo.

## Feature documentation for contributors and agents

Start with the [feature guide index](docs/features/README.md) for ownership, dependencies, and the change workflow. Each guide explains current behavior, source files, failure cases, extension points, and validation:

- [Logging a visit](docs/features/logging-visits.md)
- [Today's visits](docs/features/todays-visits.md)
- [Offline storage with ObjectBox](docs/features/offline-storage.md)
- [Shop-front photos](docs/features/photos.md)
- [Sync and retry](docs/features/sync-and-retry.md)
- [Android release APKs and GitHub distribution](docs/features/android-releases.md)

## Releases

See the [v1.0.0 release README](docs/releases/v1.0.0/README.md) for download links, installation, features, limitations, and the APK checksum.

## Demo

[Watch the app walkthrough](docs/demo.mp4).

<img src="docs/today.png" alt="Today’s visits showing a saved and synced shop visit" width="300">

The walkthrough uses the integration test's illustrated shop-front fixture. It shows saving with the local sync service unavailable, rebuilding the app state and reopening the database, then syncing successfully. Image selection is replaced in this automated demo; the normal app uses the system camera/gallery.

## Requirements

| Tool / platform | Requirement |
| --- | --- |
| Flutter | **3.50.3 stable** minimum and tested; pinned in `.fvmrc` |
| Dart | **3.14.3**, bundled with the pinned Flutter SDK; `<4.0.0` |
| Android phone/emulator | **Android 7.0 / API 24+** |
| Android build tools | JDK **17**, Android SDK platform **36**, NDK **28.2.13676358** |
| Gradle / Android Gradle Plugin | **9.5.0 / 9.3.2**, selected by the checked-in wrapper and settings |
| iPhone / iOS simulator | **iOS 15.0+** |
| iOS build host | macOS with Xcode; tested with **Xcode 27.2** and its iOS 27.2 simulator runtime |

Use the tested Flutter/Xcode versions for the most repeatable setup. Older Xcode versions have not been verified. Flutter 3.50 uses the separate `material_ui` package, which is included as a dependency. `pubspec.lock` pins package resolution.

## Run

Install [Flutter](https://docs.flutter.dev/install) and the Android or iOS toolchain. The first build needs internet access to download SDK artifacts and dependencies. The running app needs no server, account, API key, or network access.

### One-command start

With Flutter **3.50.3** installed and an Android emulator, iOS simulator, or phone ready, run this from the repository root:

```sh
flutter run
```

This automatically installs the project dependencies, builds the app, and launches it. If several supported devices are available, select one when prompted. No separate `flutter pub get`, code generation, or ObjectBox host-library installation is needed to run the app. Complete the platform setup below once before the first run.

### Using an older Flutter version?

For the exact tested version, install [FVM](https://fvm.app/documentation/getting-started/installation) once, then run:

```sh
fvm use 3.50.3
```

This downloads Flutter 3.50.3 if needed and selects it for this project. Then use **`fvm flutter run`** as the single launch command. The checked-in `.fvmrc` already pins this version. See the [FVM command reference](https://fvm.app/documentation/guides/basic-commands).

If you prefer to update your global Flutter installation, run:

```sh
flutter upgrade
```

This updates to the latest Flutter release on your current channel, which may be newer than the tested version. Use the FVM option above for a repeatable interview review. See [Flutter upgrade instructions](https://docs.flutter.dev/install/upgrade).

### Android

1. Install Android Studio, the Android SDK platform 36, command-line tools, and an emulator image (API 24 or newer). Install NDK 28.2.13676358 through SDK Manager if Flutter does not install it automatically.
2. Set up JDK 17. If Flutter selects another JDK, point it at JDK 17 with `flutter config --jdk-dir=/absolute/path/to/jdk17`.
3. Run `flutter doctor --android-licenses`, then resolve Android warnings in `flutter doctor -v`.
4. Start an AVD in Android Studio, or attach a phone with USB debugging enabled. Run `flutter run -d <android-device-id>`.

Build a review APK with `flutter build apk --debug`; output: `build/app/outputs/flutter-apk/app-debug.apk`. Release builds use a dedicated private signing key; see the release setup below.

### Release APK for sharing

With the private release signing files present, build with:

```sh
flutter build apk --release
```

The installed launcher name is **Field Note**, and the Android application ID is **`com.example.field_notes`**. This is a separate installation from the earlier prototype; its local data is not imported. Output: `build/app/outputs/flutter-apk/app-release.apk`. A clean checkout needs the one-time [release signing setup](docs/features/android-releases.md#signing-setup); debug runs do not need release keys. AGP is patched to **9.3.2** to fix the JDK 17 lint crash without disabling checks.

See [release APKs and GitHub distribution](docs/features/android-releases.md) for signing backup, verification, and upload steps. After publishing `fieldnotes.apk` to a public GitHub release marked latest, the shareable URL will be:

```text
https://github.com/kmvignesh/field_notes/releases/latest/download/fieldnotes.apk
```

The link becomes live only after the release and asset are published.

### iOS

1. Install Xcode 27.2, open it once to finish component setup and accept its license, and install an iOS simulator runtime.
2. Start Simulator from Xcode, then run `flutter devices` and `flutter run -d <simulator-id>`.
3. ObjectBox 5.3.2 uses CocoaPods on iOS alongside Flutter's Swift Package Manager integration. Install CocoaPods (`pod --version`; tested with CocoaPods **1.16.2**) before running Flutter. Flutter runs `pod install` automatically; `ios/Podfile` and `Podfile.lock` are included. A simulator build requires no Apple developer team: `flutter build ios --simulator --debug`.
4. For a physical iPhone, open `ios/Runner.xcworkspace` in Xcode. Select your own team under Runner → Signing & Capabilities, use a unique bundle identifier if needed, enable Developer Mode on the phone, and run it.

Camera and photo-library usage descriptions are already in `ios/Runner/Info.plist`. The iOS simulator has no real camera; use **Gallery** with a JPEG/PNG imported into Simulator. Physical camera capture and permission prompts need a real-device check. No microphone or broad Android storage permission is requested.

## Review the offline flow

1. Turn **Demo sync service** off. This simulates an unavailable endpoint deterministically.
2. Tap **Log a visit**, enter a shop name, choose an outcome, add a camera/gallery photo, and optionally write a note. Tap **Save visit**.
3. The visit appears with **Saved locally**, then **Retry scheduled** after the simulated upload fails. Turn on airplane mode if you also want to check local saving without network access.
4. Force-close the app and reopen it without uninstalling it or clearing its data. The visit and thumbnail remain. The demo service defaults to available on a fresh launch, so pending visits may sync immediately or when their stored retry time arrives.
5. Turn the service on, or tap **Retry pending visits** to bypass the backoff. The visit changes to **Synced**. Pull to refresh also requests a retry.

The demo service is an **in-process local stub**. It does not contact a remote server, detect the actual network, or back up your data. Airplane mode alone does not make the stub fail; use its switch for that. A real endpoint can implement `VisitEndpoint` without changing storage or the screens.

## How it works

### App flow diagram

```mermaid
flowchart TD
    Launch["Launch or reopen app"] --> Load["Open ObjectBox and load saved visits"]
    Load --> Today["Show today's visits and sync status"]
    Today --> Form["Log a visit: shop, outcome, note, photo"]
    Form --> Valid{"Required fields valid?"}
    Valid -->|No| Form
    Valid -->|Yes| Save["Flush permanent photo, then commit visit to ObjectBox"]
    Save --> Saved{"Local save successful?"}
    Saved -->|No| Error["Keep form open and show storage error"]
    Error --> Form
    Saved -->|Yes| Pending["Confirm saved on phone; show Pending"]
    Pending --> Worker["Single sync worker checks pending visits due for retry"]
    Load --> Worker
    Trigger["Foreground timer, resume, or manual retry"] --> Worker
    Worker --> Upload["Upload to local stub using stable visit UUID"]
    Upload --> Result{"Upload accepted?"}
    Result -->|Yes| Synced["Commit Synced status in ObjectBox"]
    Result -->|No| Retry["Persist attempt count and next retry time in ObjectBox"]
    Synced --> Today
    Retry --> Today
    Retry --> Wait["Wait for retry time while app is open"]
    Wait --> Worker
```

A visit is acknowledged only after the local save succeeds. Pending work survives restarts; a later retry reuses the same visit UUID. Manual retry bypasses the stored delay. Photos remain in permanent phone storage, with their relative paths stored in ObjectBox.

### Code structure

- `lib/data/visit.dart`: immutable visit values, independent of the storage engine.
- `lib/data/visit_record.dart`: ObjectBox entity with its local numeric ID and a unique visit UUID.
- `lib/objectbox.g.dart` and `lib/objectbox-model.json`: generated bindings and schema history; keep both in version control.
- `lib/data/visit_repository.dart`: ObjectBox store, queries, transactions, and durable queue state. No separate in-memory queue to lose on restart.
- `lib/data/photo_store.dart`: copies temporary picker output into app support storage and flushes it before inserting the visit. Stores relative photo names because iOS container paths can change. Recovers interrupted Android image selection where supported by `image_picker`.
- `lib/sync/sync_service.dart`: injectable endpoint and clock, serialized worker, retry rules, and stable visit IDs for duplicate protection.
- `lib/app_controller.dart`: screen state and foreground retry timer. Uses a small Riverpod notifier, without code generation.
- `lib/ui/`: today's visits and the visit form. The form keeps all fields mounted so scrolling cannot bypass validation.

A successful **Save** means the photo write and ObjectBox put have completed. A storage error leaves the form open with its entered values. If the app stops between writing a photo and inserting its record, an unreferenced photo may remain; the visit is never falsely acknowledged. ObjectBox changes are atomic. Removing the app or clearing its data removes these local records.

### Sync rules

- Retry on launch/resume, during foreground polling, or manually. Foreground polling checks for work once per second.
- After each upload failure, persist the attempt count and next retry timestamp. Delays: **5, 10, 20, 40, 80, 160, then 300 seconds**, capped at five minutes. Manual retry bypasses the timestamp.
- Multiple triggers share one worker. A failed visit does not stop later queued visits from being attempted.
- Uploads reuse the visit UUID. The stub deduplicates accepted IDs in memory; a real server must persist idempotency keys and associate the photo with that same ID. This handles a crash after server acceptance but before the local success update.
- `Syncing` is transient UI state. The durable record remains pending until success is committed, so an interrupted upload is retried.
- Today's list uses the phone's local date. Pending visits from **all dates** remain eligible for upload.
- Automatic work pauses in the background and resumes when reopened. An already running upload can finish. No terminated-app background scheduler is included.

## ObjectBox setup and code generation

Mobile native libraries are bundled by `objectbox_flutter_libs`. The standard ObjectBox database is used; sync remains our local stub and retry worker. No ObjectBox Sync service is configured.

ObjectBox 5.3.2 currently emits Flutter warnings about future Kotlin Gradle Plugin and Swift Package Manager compatibility. The pinned Flutter version builds successfully with these warnings; keep the tested versions together.

Generated bindings and the model JSON are included, so a fresh checkout can run after `flutter pub get`. After changing `VisitRecord`, regenerate with:

```sh
dart run build_runner build
```

Keep `lib/objectbox-model.json` in version control; its IDs preserve ObjectBox schema history. Do not delete and recreate it when changing the entity.

This replaces the initial SQLite prototype. Existing `visits.db` files are left untouched but are **not automatically imported** into the new `objectbox/` store. Photos are still kept in permanent app support storage. Use a fresh install for reviewing this version.

## Tests

ObjectBox host tests need its native library once per checkout. From the repository root, run the checked-in installer (macOS/Linux, or Git Bash on Windows x64). It downloads the pinned **5.3.2** release into `lib/`, without a system installation; the binary is ignored by Git. It requires `curl` and `unzip` (`tar` on Linux). This step is unnecessary for running the Android/iOS app.

```sh
bash tool/install_objectbox_test_library.sh
flutter analyze
flutter test --coverage
flutter test integration_test/visit_flow_test.dart -d <android-or-ios-device-id>
```

Unit tests use real ObjectBox stores in temporary directories and an injected clock/endpoint. They verify failure → persisted retry after reopening storage → success, backoff and cap, skipping synced rows, concurrent triggers, and continuing through a failed queue. A controller regression test checks loading completion and permanent photo copying. A widget test checks empty state, navigation, and required form validation.

The integration test uses native ObjectBox and filesystem storage on a device/simulator. It saves a fixture photo visit while uploads fail, disposes app state, closes and reopens the database, verifies the photo, and retries successfully. It uses an isolated database under app support storage. It does **not** test native picker permission dialogs or physically terminate the OS process. Use the force-close checklist above for that manual check. Coverage output is `coverage/lcov.info`.

## Verification

| Current ObjectBox check | Result |
| --- | --- |
| `flutter analyze` | Clean |
| `flutter test --coverage` | 7 tests passed |
| Android integration flow | Passed on Android 13 / API 33 emulator |
| iOS integration flow | Passed on iPhone 18 Pro, iOS 27.2 simulator |
| Normal Android debug APK (arm64) | Built successfully |
| Signed universal Android release APK | Built with AGP 9.3.2 / JDK 17; signature and alignment verified; installed and launched on Android 13 emulator |
| Normal iOS simulator debug app | Built successfully |

The walkthrough was recorded again using the ObjectBox build. The integration tests reopen the actual ObjectBox store and verify that visit fields, retry metadata, and the photo path survive.

Physical-camera capture and iOS native picker/permission dialogs require real-device checks. The recording uses a fixture picker as described above.

## Scope and tradeoffs

- Exactly two screens. No login, editing, deletion, history screen, location tracking, or real backend.
- Saved visits and photos survive normal restarts. Unsubmitted text in the form is not a saved visit and is not restored after process termination. Android picker recovery restores the photo where the platform supports it.
- Synced records and their photos remain local. The stub provides no remote backup. There is no pruning, legacy SQLite import, or orphan-photo cleanup yet.
- The local stub deliberately does not model real HTTP timeouts, authentication failures, or server validation errors. A production transport needs timeout/cancellation, durable server-side deduplication, and an error policy.

Package behavior references: [image_picker setup and recovery](https://pub.dev/packages/image_picker), [ObjectBox setup](https://docs.objectbox.io/getting-started).
