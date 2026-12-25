# Apple API validation

Phase 0.2 runtime evidence collected on December 5, 2026. Runtime coverage is partial. Foldada can plan around image export, while direct application to user targets remains disabled pending the recovery and environment checks below.

## Test environment

- macOS 27.2.1 (26B131), arm64, Xcode 27.2 and macOS SDK 27.2.
- A temporary native Swift executable ran from the managed command environment and from the local user session with the runner's additional restrictions removed. The executable had no App Sandbox entitlement or user-selected access grant. The tool sandbox results do not represent a production App Sandbox session.
- Tests used original, generated images, plain files and folders in a temporary directory. Each icon round trip used separate processes to prepare, apply, restore and verify. No wallpaper setter was called.

## Capability matrix

| Capability | Result | Product decision |
| --- | --- | --- |
| Apply a custom icon to a writable regular file or directory | In the local session, `NSWorkspace.setIcon` changed the effective icon for all four fixtures, including initially default and initially custom targets. A fresh process observed each change. In the managed runner the setter returned success, while the icon read did not consistently reflect the change. | Treat a successful return as one signal. Require independent read-back and backup verification before allowing user-target writes. |
| Restore a known default icon | Calling `setIcon(nil, forFile:, options: [])` restored the original effective appearance on the default file and directory. A fresh process verified both cases and their payloads. | Reset-to-default is viable when Foldada can establish the original state. A missing custom-icon value alone is insufficient on the tested host. |
| Restore a known custom icon | Reapplying a saved TIFF made from the fixture's original generated image restored the prior effective appearance of the custom file and directory. Verification in a fresh process matched representation dimensions and rendered pixels at six sizes, with unchanged payloads. | A known original is recoverable for these fixtures. Arbitrary pre-existing custom icon data and fidelity remain unverified. |
| Read an arbitrary original custom icon | Foundation's `URLResourceKey.customIconKey` returned no image for custom file and directory fixtures, using both single-key and bulk lookup. AppKit's `icon(forFile:)` returned their differing effective icons in the local session. | The tested APIs did not reliably distinguish a default baseline from an existing custom one or capture the original representation data. Disable direct icon and batch application on user items until a supported recovery method passes validation. |
| Reject read-only items | A temporary file and folder with write permissions removed were reported as unwritable. `setIcon` returned false for both. | Preflight access and eligibility per item. File-provider, package, link, protected-path and permission-change scenarios still need coverage. |
| Export PNG and ICNS | Image I/O encoded and reopened one 512 × 512 synthetic image with an alpha channel in each format. | Use PNG as the general export. Offer ICNS on macOS after verifying required representations and import compatibility. This probe covered one raster size. |
| Read display geometry | The managed runner reported zero screens. The local session reported one display at 1496 × 967 points, 2× scale, with a 27.5-point top safe-area inset and both top auxiliary areas. | Use public geometry as a preview input on tested configurations. Keep user-adjustable notch coverage and allow export with coverage off. Multiple displays and no-notch hardware remain untested. |
| Back up and restore wallpaper | The local session returned a wallpaper URL and three options, while the URL did not resolve to a readable regular file through the probe. No adequate prior-state backup could be established. | Offer wallpaper export. Allow direct application with a restore record when the current wallpaper is an existing image file, and ask first in other states. See the follow-up below. |
| User-selected access from App Sandbox | Verified for editor import and export through native open and save panels in the follow-up. System-level icon changes and persistent bookmarks remain untested. | Validate selected targets, denied access, permission expiry and recovery after relaunch before enabling writes from a sandboxed build. |

The probe used a fresh URL for custom-icon lookups and compared effective icon representations and pixel digests at 16, 32, 64, 128, 256 and 512 pixels. It verified ordinary file data and a sentinel file inside each directory. It made no claim about preserving arbitrary source icon metadata or bytes. The wallpaper read did not infer the original mode from the returned URL or log the URL itself.

## Follow-up validation

A second read-only probe used Darwin `getattrlist` with `ATTR_CMN_OBJTYPE`, `ATTR_CMN_FNDRINFO` and `FSOPT_NOFOLLOW`. It read the SDK-defined `finderFlags` field from `FileInfo` or `FolderInfo` and converted the big-endian value before checking `kHasCustomIcon`. It correctly distinguished the four existing local fixtures after restoration. This supplies candidate evidence of default versus custom state on these targets. Capturing the original custom image data, provider behavior and access to Finder metadata from a sandboxed selection still need verification. [Apple getattrlist manual](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/getattrlist.2.html)

The development Icon Editor ran with App Sandbox and user-selected read/write entitlements on macOS 27.2.1. The native open panel imported an external synthetic PNG. After changing its scale in the editor, both native save panels exported transparent 512 × 512 PNG and ICNS files. This validates scoped access for the editor's open and save flow. The tests did not grant persistent access or attempt system-level icon changes from that app.

On December 24, 2026 a sandboxed probe tested wallpaper changes on macOS 27.3 with one display and a static image. `setDesktopImageURL` applied an image from the probe's container, and `desktopImageURL` returned the new URL. The probe could set an existing image again without permission to read it. Restoring failed with a file-not-found error when the original had been moved, although macOS still displayed it and reported the old URL. A file status check from the sandbox distinguishes a missing file from an unreadable one. A Space created while the test image was showing inherited it. Foldada therefore checks that the current wallpaper file exists before a change and warns when it cannot return to it. Dynamic wallpapers, rotating folders and multiple displays remain untested.

A second check on the same date covered the quarantine mark that macOS adds when the sandboxed Foldada build sets a file or folder icon. Items without a mark received `0082` with Foldada as the agent, and undo left it in place. A file marked as a Safari download kept its agent, date and identifier. File data stayed identical. TXT, PDF, PNG, DOCX, CSV and HTML files, a ZIP archive and a folder were opened from Finder in TextEdit, Preview, Word, Numbers, Safari and Archive Utility. None produced a warning, and Word did not open its document in a protected view. A file extracted from the marked archive inherited a mark (`0081`). Apps or scripts inside a marked archive or disk image may therefore meet a Gatekeeper check, which was not tested. A Finder window that was already open briefly kept showing the previous icons after undo.

Image enlargement was checked on December 24, 2026 on an M1 Pro with macOS 27.3. `VTSuperResolutionScalerConfiguration` reported support for a scale factor of 4 with half-float RGBA buffers. The model download reported error -19743 while the model status changed to ready, and processing then succeeded. Foldada therefore relies on the model status after a download. A 1672 × 941 wallpaper took about 3 seconds. The first run inside the sandboxed app took more than 6 seconds, and the wallpaper it saved matched the enhanced render exactly. Other Macs, download failures and a first download from the sandboxed app remain untested.

## Minimum macOS proposal

Use **macOS 26.0** as a provisional deployment target. The probe built with the 27.2 SDK and the Mach-O deployment target was confirmed as 26.0. Runtime behavior was observed only on macOS 27.2.1. Confirm runtime compatibility on macOS 26 and each OS version the project intends to support before publishing the minimum.

## Outstanding validation

1. Re-run the icon matrix on a representative macOS 26 host and in a real App Sandbox session with user-selected access. Include selection of a file and directory, bookmark relaunch, read-only or expired authorization, and rejection of changed targets.
2. Validate the Finder metadata check in the remaining environments and establish a supported method to capture an arbitrary custom icon before any mutation. Check default and custom recovery with multiple image representations, per-item verification and partial batch interruptions.
3. Exercise an explicitly approved disposable desktop configuration with a known restorable static wallpaper, then test other candidate states only when the exact original can be backed up. Cover multiple displays, display changes and screens with and without a notch. Keep export available in states where exact recovery is unverified.

## Apple references

- [NSWorkspace icon and desktop image APIs](https://developer.apple.com/documentation/appkit/nsworkspace)
- [Foundation custom icon resource key](https://developer.apple.com/documentation/foundation/urlresourcekey/customiconkey?language=objc)
- [NSScreen geometry and safe areas](https://developer.apple.com/documentation/appkit/nsscreen)
- [Desktop image options](https://developer.apple.com/documentation/appkit/nsworkspace/desktopimageoptionkey?changes=_3)
- [Image I/O](https://developer.apple.com/documentation/imageio)
- [Accessing files from the macOS App Sandbox](https://developer.apple.com/documentation/security/accessing-files-from-the-macos-app-sandbox)
