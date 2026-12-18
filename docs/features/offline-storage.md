# Offline storage with ObjectBox

[Feature index](README.md)

ObjectBox is the persistent source of truth for visits and the upload queue. Photo bytes are separate permanent files. There is no durable queue that exists only in controller memory.

## Code and storage layout

| File | Responsibility |
| --- | --- |
| [main.dart](../../lib/main.dart) | Opens app support storage and injects the repository/PhotoStore into ProviderScope |
| [visit.dart](../../lib/data/visit.dart) | Immutable domain value |
| [visit_record.dart](../../lib/data/visit_record.dart) | Mutable ObjectBox entity and domain mappings |
| [visit_repository.dart](../../lib/data/visit_repository.dart) | Store ownership, inserts, queries, atomic status updates |
| [objectbox.g.dart](../../lib/objectbox.g.dart) | Generated bindings; regenerate instead of hand-editing |
| [objectbox-model.json](../../lib/objectbox-model.json) | Schema ID history; keep in version control |

```text
getApplicationSupportDirectory()/
  objectbox/        ObjectBox-managed store files
  photos/           Permanent photo files referenced by relative name
```

`main()` opens the store before rendering the normal app. An open failure shows a storage error screen and does not clear existing data. The store remains open for the normal app lifetime; tests close it explicitly before reopening or removing their temporary directory.

## Record contract

| Field | Meaning |
| --- | --- |
| `objectboxId` | ObjectBox numeric primary key; local storage identity |
| `visitId` | Unique stable UUID, exposed as `Visit.id`; upload idempotency key |
| `shop`, `outcome`, `note` | Saved form values |
| `photoName` | Relative filename in PhotoStore, not an absolute container path |
| `createdAt` | Visit creation time; persisted with millisecond date precision |
| `synced` | False until upload acceptance is recorded locally |
| `attempts` | Failed upload count; starts at zero and is retained after success |
| `nextRetryAt` | Nullable persisted retry timestamp; cleared on success |

`insert()` uses `PutMode.insert` and the unique UUID index rejects duplicates. `all()` returns newest records first. `pending()` returns all unsynced records oldest first, across dates. Query handles are closed after use. Status updates query by UUID and perform read-modify-write in a write transaction using `PutMode.update`; a missing record is an error.

## Changing the schema

1. Change the immutable `Visit` value and/or `VisitRecord`, including both mappings when a domain field changes.
2. Preserve existing ObjectBox entity/property IDs. A rename or type change needs an explicit compatibility plan using the existing schema history; do not delete the model JSON to regenerate IDs.
3. Add compatible constructor defaults for old records where appropriate, then run `dart run build_runner build`.
4. Review and keep both `lib/objectbox.g.dart` and `lib/objectbox-model.json`. Test opening an existing-store fixture when the schema changes; reopening a newly created store alone does not prove upgrade compatibility.
5. Run the host persistence tests and device integration tests for affected platforms.

The packages `objectbox`, `objectbox_flutter_libs`, and `objectbox_generator` are pinned to 5.3.2. The host-library installer also pins 5.3.2; review it and native platform setup when upgrading these dependencies. iOS uses CocoaPods for ObjectBox alongside Flutter's Swift packages.

## Durability boundaries and checks

A save flushes the photo first, then awaits the ObjectBox put. There is no transaction spanning the filesystem and ObjectBox. Preserve that ordering and acknowledgment rule. App uninstall/data clearing removes local storage; the stub provides no backup. The earlier SQLite `visits.db` is preserved if present but has no importer in this version.

[Sync/repository tests](../../test/sync_service_test.dart) use real temporary stores to test persisted retry metadata after close/reopen, success updates, duplicate UUID rejection, and queue behavior. The [controller test](../../test/app_controller_test.dart) checks the permanent photo copy. The [device test](../../integration_test/visit_flow_test.dart) exercises native stores. Use `bash tool/install_objectbox_test_library.sh` before host tests on a fresh checkout; native binaries are ignored by Git.

Related: [photo durability](photos.md), [sync state](sync-and-retry.md).
