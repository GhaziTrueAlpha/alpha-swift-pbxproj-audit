# Xcode Project Auditor

> Xcode project files silently accumulate duplicate object IDs, build files pointing at deleted objects, missing file references and source files nobody added to the target. Xcode Project Auditor parses project.pbxproj, resolves group paths against the source tree, and reports every integrity problem as text or JSON for CI.

**Stack:** Swift

**Status:** v0.22.0 development checkpoint (2026-11-30)

## Recent checkpoints
- v0.17.0 (2026-09-01): harden object scanner for quoted braces and escaped values
- v0.18.0 (2026-09-13): review skip asset catalogs and sort findings deterministically implementation notes in DEVLOG
- v0.19.0 (2026-10-10): skip asset catalogs and sort findings deterministically
- v0.20.0 (2026-10-17): prepare extend tests for quoted braces, multiline lists and orphan toggle implementation notes in DEVLOG
- v0.21.0 (2026-11-25): extend tests for quoted braces, multiline lists and orphan toggle
- v0.22.0 (2026-11-30): refine finalize CLI summary output, missing file checks and orphan switch implementation notes in DEVLOG

## Next milestone
- v1.0.0: finalize CLI summary output, missing file checks and orphan switch
