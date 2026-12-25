# Safety

## Supported operations

Use documented public Apple APIs and user-authorized access. Preserve protected files, SIP, Gatekeeper and application signatures. Exclude application bundles, protected locations and targets whose access or identity cannot be verified. Support only direct writes that have a validated recovery path. Provide export or cancel when eligibility fails.

## Apply, back up and restore

1. Show the user the targets, proposed changes and any skipped items before confirmation.
2. Resolve and revalidate target identity, permissions and protection status immediately before use. Reject paths that resolve outside the approved scope and prevent concurrent changes by Foldada to the same target.
3. Save a durable, target-specific backup and history entry before the write. Record enough state to distinguish a default appearance from a custom one. For display settings, preserve the prior settings and any image data required to restore them.
4. Apply and verify each item independently. Record outcomes per item, keep successful changes restorable, and stop starting new items when the user cancels.
5. On restore, check target identity and intervening edits. Pause on conflicts or insufficient evidence and show the user the affected items. Keep the backup when a restore fails or an interrupted operation remains unresolved.

Bulk changes by file type follow the same rules for every item. They skip items with any custom icon, leave repositories alone, share a group identifier in the history and can be undone together.

## Import and privacy

Treat all imported files and themes as untrusted. Version 1 themes embed a single raster and are decoded without file extraction. Validate supported types and manifest versions, enforce file-count and decoded-size limits, and reject unsafe paths, links and duplicate entries. Stage extraction inside app-controlled storage and validate the package before accepting it. Import must never trigger application automatically.

Keep version history, backups, permission data and original user paths out of shared theme exports. Foldada stores explicit design versions in local Application Support and asks for confirmation before replacing an open design or deleting a saved version. Provide user-controlled retention and deletion with clear feedback when deleting a backup removes a restore option.
