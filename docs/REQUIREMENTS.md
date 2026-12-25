# Requirements

Each requirement has an observable acceptance criterion. Supported formats, minimum OS versions and direct-write capabilities will be established in later phases.

| ID | Requirement | Acceptance criterion |
| --- | --- | --- |
| R1 | Import and edit icons locally. | Import a supported image chosen by the user, preview scaling and positioning with transparency, and export the edited icon. The selected source remains intact. |
| R2 | Apply an icon to one eligible item. | Show the selected target and proposed icon before confirmation. Apply through a verified public API after backup succeeds, and record the per-item result. |
| R3 | Apply icons in batches where supported. | Preview target-to-icon assignments and preflight each target. Report success, failure and skips per item, and make completed changes recoverable after cancellation or partial failure. |
| R4 | Provide Wallpaper Studio. | Preview crop and composition for the chosen display or export dimensions. Export the rendered image locally and offer direct application only on a verified target. |
| R5 | Offer optional notch coverage. | Reserve a black band only at the top, from 0.0% to 15.0% of the output height in 0.1-percentage-point steps. Add the band above the entire image. Keep the image proportions and compute the output height from the selected width and coverage. Preview and export the same layout. |
| R6 | Import and export themes. | Round-trip a supported version of a theme and its embedded assets. Reject invalid or unsupported themes before changing the editor state. Applying a theme requires a separate preview and confirmation. |
| R7 | Keep local history and backups. | Record target identity, operation outcome and backup reference. Halt a direct write when a recoverable baseline cannot be captured and saved. |
| R8 | Restore supported changes. | Restore verified prior state, including the distinction between default and custom appearance when applicable. Detect missing or changed targets and report success or failure for each item. |
| R9 | Keep core workflows local. | Complete import, editing, export, history and recovery offline. Themes exclude operation history, backup data, access tokens and absolute user paths. |
| R10 | Release on macOS first, then iOS and iPadOS. | Document tested capabilities per platform. On targets where direct writes are unavailable, users can still prepare and export assets. |
| R11 | Browse a local image library. | Show thumbnails from one folder chosen by the user, reopen it after relaunch with read-only access, and open a selected image in an editor. The folder and its images remain unchanged. |

Local design versions preserve the editable image and settings across app launches. This workflow restores an editor design. Requirements R7 and R8 also cover future recovery from direct system changes. The supported target rules and recovery gates are defined in [Safety](SAFETY.md).
