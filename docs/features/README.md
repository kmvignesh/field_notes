# Feature guides

These guides describe the implemented app and the rules to preserve when changing it. Start with the [project README](../../README.md) for setup, the app flow diagram, and the demo. Read the relevant feature guide before editing its code; verify behavior against the current source when it differs from these notes.

| Feature | Guide | Main responsibility |
| --- | --- | --- |
| Log a visit | [Logging visits](logging-visits.md) | Validation, local save, and confirmation |
| Today's visits | [Today's list](todays-visits.md) | Local date filtering, cards, counts, and statuses |
| Offline storage | [ObjectBox persistence](offline-storage.md) | Durable visit records, schema, and repository |
| Shop-front photos | [Photo handling](photos.md) | Picker, permanent files, and Android recovery |
| Upload and retry | [Sync and retry](sync-and-retry.md) | Queue processing, backoff, lifecycle, and stub endpoint |
| Android distribution | [Release APKs](android-releases.md) | Release build, signing, verification, and GitHub handoff |

## Ownership and dependencies

```mermaid
flowchart LR
    UI[Two screens] --> Controller[AppController / Riverpod]
    Controller --> Repo[VisitRepository / ObjectBox]
    Controller --> Photos[PhotoStore / permanent files]
    Controller --> Sync[SyncService]
    Sync --> Repo
    Sync --> Endpoint[VisitEndpoint / local stub]
```

`main()` opens storage and injects dependencies. Screens own temporary form state and rendering. The controller owns shared screen state and sync triggers. The repository owns persistent visit state. The sync service owns queue processing; it does not save new form submissions.

## Validation commands

Run commands from the repository root with the tested SDK in the main README. Use `fvm flutter` / `fvm dart` if FVM selects that SDK.

```sh
flutter analyze
flutter test --coverage
flutter test integration_test/visit_flow_test.dart -d <device-id>
```

For host tests, first run `bash tool/install_objectbox_test_library.sh` once per checkout. Mobile app runs do not require this host library. If the entity changes, run `dart run build_runner build` and keep both generated bindings and model JSON.

## Making a change

1. Read the affected guide and its source links; inspect current local changes before editing.
2. Keep the two-screen interview scope unless the requested feature changes it. Keep persistence and upload decisions outside widget code.
3. For behavior changes, update or add a focused test in the test file named by the guide. Use a real temporary ObjectBox store for persistence assertions.
4. Run analysis and the relevant tests. Verify native storage or photo changes on the affected platforms; a fixture picker does not test permission dialogs.
5. Update the affected guide and the README if setup, visible behavior, or scope changes. Refresh demo assets when the demonstrated flow changes.

The README's verification table records previously completed checks; update it only with results actually obtained for the change. Document remaining checks rather than reporting them as passed.
