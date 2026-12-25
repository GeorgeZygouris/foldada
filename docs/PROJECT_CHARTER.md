# Project charter

Foldada helps people design and reuse icons and wallpapers and reversibly apply supported changes to items they select. The app is intended to be free and open source, with a macOS release first and iOS and iPadOS releases afterward.

## Product scope

- Icon import, editing, preview and export, plus individual and batch application on eligible targets.
- Wallpaper Studio with preview, composition, optional notch coverage and export.
- Versioned theme import and export for transferring assets and design settings.
- Local history, backups and restoration for supported direct changes.

## Commitments

- Use Swift and SwiftUI with documented Apple APIs for platform integration.
- Perform editing and storage locally, with no account, cloud service or network transfer required for core workflows.
- Preserve OS protections and application signatures. Offer export when a direct write is unsupported.
- Adopt a source license before public distribution. Clear asset rights independently of the source license.
- Keep the existing collection outside the repository until provenance, license and public distribution rights are resolved.

Phase 0.0 establishes the project documents and local Git history. The [roadmap](../ROADMAP.md) defines when research, validation and implementation can begin.
