# Project map

| Path | Purpose |
| --- | --- |
| [README.md](README.md) | Product overview and documentation entry point |
| [PROJECT_MAP.md](PROJECT_MAP.md) | Repository layout and development baseline |
| [ROADMAP.md](ROADMAP.md) | Phases and completion criteria |
| [Foldada.xcodeproj](Foldada.xcodeproj/project.pbxproj) | Dependency-free Xcode macOS application target |
| [Foldada](Foldada/FoldadaApp.swift) | SwiftUI Icon Editor, Wallpaper Studio, image library, included collection, folder and file icons, unified look by file type, appearance setting, wallpaper changes, image enhancement, local image rendering, editable themes and version history |
| [design/AppIcon.svg](design/AppIcon.svg) | Vector source of the app icon |
| [Foldada/Collection](docs/ASSET_REGISTER.md) | Wallpapers, folder icons and file type icons included with the app |
| [design/collection](design/collection/export.sh) | Code that draws the included collection |
| [.gitignore](.gitignore) | Local build output, user state and private working directories |
| [docs/PROJECT_CHARTER.md](docs/PROJECT_CHARTER.md) | Purpose, scope and release commitments |
| [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) | Product requirements and acceptance criteria |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Planned components, data flow and platform boundaries |
| [docs/SAFETY.md](docs/SAFETY.md) | Authorization, backups, restore and import safeguards |
| [docs/OPEN_SOURCE_RESEARCH.md](docs/OPEN_SOURCE_RESEARCH.md) | Phase 0.1 evidence, dependency decisions and license recommendation |
| [docs/APPLE_API_VALIDATION.md](docs/APPLE_API_VALIDATION.md) | Phase 0.2 runtime evidence and remaining capability checks |
| [docs/ASSET_REGISTER.md](docs/ASSET_REGISTER.md) | Origin and rights of the included and external collections |
| [LICENSE](LICENSE) | MIT License |
| [docs/GUIDE.md](docs/GUIDE.md) | How to use every feature |
| [docs/RELEASE.md](docs/RELEASE.md) | Public release status and outstanding decisions |
| [docs/NAMING_REVIEW.md](docs/NAMING_REVIEW.md) | Working names and clearance criteria |
| [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) | Third-party inventory and notice requirements |

## Development baseline

Observed on December 5, 2026.

| Component | Observed value |
| --- | --- |
| Host | macOS 27.2.1 (26B131), arm64 |
| Selected developer directory | `/Applications/Xcode.app/Contents/Developer` |
| Xcode | 27.2 (27B52) |
| Swift | Apple Swift 6.4.2 |
| SDKs | macOS 27.2 and iPhoneOS 27.2 |
| Git | 2.54.0 (Apple Git-157) |

These versions describe the local tooling. Minimum supported OS versions and build requirements will be selected after capability validation. The foundation and research phases have no build target.
