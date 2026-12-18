# Working on Fieldnotes

Read [README.md](README.md) for setup, supported versions, scope, and the app flow. Then read the relevant [feature guide](docs/features/README.md) before changing code. The feature guides describe current behavior and the source files that own it.

- Preserve local-save-before-confirmation, permanent photo ownership, stable visit UUIDs, and persisted retry state when extending the app.
- Keep ObjectBox schema history in `lib/objectbox-model.json`; regenerate bindings instead of hand-editing `lib/objectbox.g.dart`.
- Keep the implementation small and the two-screen scope unless the requested change expands it. Document non-obvious durability and retry decisions.
- Follow the feature index's validation workflow and update the affected guide when behavior changes. Report checks actually run and any remaining platform verification.

If a `.codegraph/` index exists, use CodeGraph before text searches or source reads to locate or understand code. Do not create an index automatically.
