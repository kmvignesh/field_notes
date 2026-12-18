# Android release APKs

[Feature index](README.md) · [Project README](../../README.md)

Build a signed release APK for direct installation and manual upload to GitHub Releases. This workflow does not publish anything automatically and does not configure Google Play signing.

## Build failure and fix

AGP 9.3.1's bundled lint crashes on JDK 17 while parsing dependency JavaDoc (`java.util.List.removeLast()` in `JavaDocParser`). The project pins **Android Gradle Plugin 9.3.2**, which contains the upstream fix. Keep Gradle 9.5.0 and JDK 17; there is no need to disable lint or patch `image_picker` sources. See [Google's AGP 9.3.2 fix list](https://developer.android.com/build/releases/agp-9-3-0-release-notes#android_gradle_plugin_932).

The ObjectBox Kotlin Gradle Plugin compatibility warning is separate. It concerns future Flutter versions and is not this lint failure. The pinned ObjectBox version still uses that integration.

## Files that own this behavior

| File | Responsibility |
| --- | --- |
| `android/settings.gradle.kts` | AGP patch version |
| `android/gradle/wrapper/gradle-wrapper.properties` | Gradle version |
| `android/app/build.gradle.kts` | Loads local credentials and signs release builds |
| `android/key.properties` | Private signing configuration, ignored by Git |
| `android/app/fieldnotes-release.jks` | Private signing key, ignored by Git |
| `pubspec.yaml` | Public version and Android version code |

Debug builds work without release signing files. The documented `flutter build apk --release` command without `android/key.properties` fails with a setup message instead of silently using the Android debug certificate.

## Signing setup

The first release key and credentials were generated locally for this project. **Back up both private files securely**; subsequent versions must use the same key to update an installed copy. Never upload the keystore or key.properties to GitHub, release assets, or public issue attachments. A clean checkout does not contain these files.

To set up a different checkout, restore those two backed-up files. For a completely new app/signing identity, create a new key once:

```sh
keytool -genkeypair -v -keystore android/app/fieldnotes-release.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias fieldnotes
```

Enter the requested identity and passwords interactively. Create `android/key.properties` using the same values:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=fieldnotes
storeFile=fieldnotes-release.jks
```

The storeFile value is relative to `android/app/`. Do not replace an existing signing identity when making an update. An existing copy with the same application ID but a different signing certificate cannot be updated in place. Uninstalling removes that copy's local visits/photos; retain any needed data first. The earlier prototype has a different ID and can remain installed alongside the new app.

## Build and verify

With local signing setup present, the single build command is:

```sh
flutter build apk --release
```

The output is `build/app/outputs/flutter-apk/app-release.apk`. This is a universal APK for Flutter's default Android architectures. It runs the same local stub as the debug app; it does not add a live backend or remote backup. For another release, increment the `version` / build number in pubspec.yaml before building, while preserving the signing key and application ID.

Use Android SDK Build Tools to check signatures and alignment:

```sh
apksigner verify --verbose --print-certs build/app/outputs/flutter-apk/app-release.apk
zipalign -c -P 16 -v 4 build/app/outputs/flutter-apk/app-release.apk
```

If those commands are not on PATH, use their full paths under your Android SDK's `build-tools/36.0.0/`. Keep release lint enabled. For application changes, also run the relevant tests listed in the feature guides; a successful APK build alone does not verify offline behavior. Install the release on a test device and check startup, photo saving, restart persistence, and the stub retry flow when those paths change.

## GitHub Releases handoff

The prepared files are under the Git-ignored `dist/` directory. Upload only the APK, checksum, and optional release notes; never upload signing material. The stable APK asset name is **fieldnotes.apk**.

1. Open [new GitHub release](https://github.com/kmvignesh/field_notes/releases/new).
2. Choose/create tag `v1.0.0` (or the version being released), add the release notes, and attach `fieldnotes.apk` and `fieldnotes.apk.sha256` from `dist/`.
3. Publish the release. For a public repository and a normal published release marked latest, share [the latest APK download](https://github.com/kmvignesh/field_notes/releases/latest/download/fieldnotes.apk). This URL only works after an asset with exactly that name has been uploaded to the latest published release. Drafts/prereleases and private repository access have different visibility.
4. A version-specific URL is `https://github.com/kmvignesh/field_notes/releases/download/v1.0.0/fieldnotes.apk` after publishing that tag and asset.

Keep the stable filename across releases to retain the latest-download URL. GitHub hosts the APK download; recipients install it on Android and may need to allow installation from their browser/file manager. This is an APK download, not a browser-hosted Flutter app.

## App identity and branding

The installed app name is **Field Note**. Android reads it from `android/app/src/main/AndroidManifest.xml`; iOS reads `CFBundleDisplayName` / `CFBundleName` from `ios/Runner/Info.plist`. Flutter's app title and home header use the same brand, and the Dart package is `field_note`.

The Android application ID and namespace are **`com.example.field_notes`**, and MainActivity's Kotlin package matches. This replaces the earlier prototype’s application ID; Android treats the new ID as a separate app, so it does not update or import data from that old installation. Keep any needed old data before removing the prototype. Future Android updates must retain `com.example.field_notes` and the same release signing key. The iOS bundle ID is unchanged; this application ID change applies to Android. The stable `fieldnotes.apk` asset name and repository URLs remain valid for previously shared download links.
