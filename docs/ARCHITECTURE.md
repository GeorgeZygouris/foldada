# Architecture

The planned app uses Swift for shared models and workflows and SwiftUI for editing, preview and confirmation. Platform-specific application services expose capabilities to the shared workflow so the interface can offer an export when an operation is unavailable.

| Area | Responsibility |
| --- | --- |
| SwiftUI interface | Icon Editor, Wallpaper Studio, themes, target review and history |
| Shared models and workflows | Design settings, theme manifests, capabilities, apply plans and operation results |
| Image pipeline | Local decoding, transformations, compositing, previews and exports |
| Local storage | Imported working copies, versioned theme data, operation history and backups |
| Platform services | User-selected access, target eligibility, backup capture, application, verification and restoration |

## Editing and export

The two macOS editors share the scoped image import and export pipeline. The Icon Editor fits a source on a transparent square. Wallpaper Studio crops to fill an explicit output canvas when notch coverage is off. When enabled, it scales the whole source image proportionally to the selected width and adds canvas height for the black band. The coverage percentage is measured against the resulting output height. Preview rendering uses the export coordinate space at a lower resolution, and full-size encoding runs off the main thread.

## Workflow and storage

Import through system file selection and retain a working copy or an authorized reference as appropriate. Hold scoped access only as needed. Store edits as settings until rendering and keep cache entries separate from backups. A version 1 theme is one binary property list with a version, one design’s settings and one embedded PNG. It contains no archive, file references or operation history. Import checks the file size and container format, then validates the version, design type, decoded image and settings before replacing the current editor state. The original theme file stays in place.

Named design versions use the same validated theme representation. A serialized local store writes each version atomically under Application Support, with separate histories for icons and wallpapers. Restoring opens a validated copy in the current editor. Export and restore operations use the existing file format and image pipeline.

For direct writes, construct a target-specific plan, preview it for confirmation and revalidate each target immediately before use. Save its backup and pending history record before mutation. Serialize operations affecting the same target, verify each result and persist the outcome. On relaunch, reconcile interrupted operations against the saved baseline and intended result before offering retry or restore.

## Apple API candidates

- AppKit `NSWorkspace` provides file and directory icon operations and per-screen desktop image operations. Phase 0.2 must verify where these calls work, how to capture exact prior custom icon state, and how to verify restoration. A displayed icon alone is insufficient evidence of whether a target had a custom icon. See the [runtime evidence and eligibility decisions](APPLE_API_VALIDATION.md). [Apple NSWorkspace documentation](https://developer.apple.com/documentation/appkit/nsworkspace)
- AppKit `NSScreen` provides display geometry and safe-area information for previewing a wallpaper composition. If geometry cannot establish a suitable mask, offer user-controlled placement in the image. [Apple NSScreen documentation](https://developer.apple.com/documentation/appkit/nsscreen)

iOS and iPadOS initially target reusable editing, preview, themes and export. Each additional application capability requires a documented public API and validation on the target platform. The [safety gates](SAFETY.md) apply even where public APIs are available.
