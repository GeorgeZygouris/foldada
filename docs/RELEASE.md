# Public release checklist

Status on December 25, 2026. Version 1.0.0 is published as source code at [GeorgeZygouris/foldada](https://github.com/GeorgeZygouris/foldada).

| Item | Status | Needed |
| --- | --- | --- |
| Clean build | Ready | A fresh copy builds in Release for Apple silicon and Intel. |
| Third-party code | Ready | No dependency is included. |
| Secrets in Git history | Ready | No key pattern was found. The public repository starts with a new history. |
| Name and identifiers | Ready | Foldada. No conflicting registration was found in TMview. See [Naming review](NAMING_REVIEW.md). |
| Source license | Ready | MIT, with Dadaist as the copyright holder. See [LICENSE](../LICENSE). |
| Owner's external collection | Owner decision | See [Asset register](ASSET_REGISTER.md). The app works with any folder of images, so it can be released without this collection. The collection included with Foldada is original and covered by the MIT License. |
| Attribution | Ready | Created by Dadaist. The owner chose to publish from the `GeorgeZygouris` account. Commits carry the name Dadaist and no real email address. |
| Signing | Owner decision | Current builds are signed ad hoc and Gatekeeper rejects them. A Developer ID certificate and notarization need a paid Apple Developer Program membership. Source-only publication does not. |
| Release build settings | Ready | The Release configuration uses the hardened runtime, leaves out the debugging entitlement and has version 1.0.0. |
| Public README | Ready | Introduction, screenshots, installation from source, recovery steps and limits. Add a download section with the first signed build. |
| Other Macs | To do | Test on macOS 26, on an Intel Mac and with more than one display. Test the image model download on a Mac without it. |
