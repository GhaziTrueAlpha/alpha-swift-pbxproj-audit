# Xcode Project Auditor

> Xcode project files silently accumulate duplicate object IDs, build files pointing at deleted objects, missing file references and source files nobody added to the target. Xcode Project Auditor parses project.pbxproj, resolves group paths against the source tree, and reports every integrity problem as text or JSON for CI.

**Stack:** Swift

**Status:** v0.4.0 development checkpoint (2021-12-21)

## Recent checkpoints
- v0.1.0 (2020-01-22): scaffold SwiftPM package with finding and report models
- v0.2.0 (2021-12-04): parse pbxproj object entries with brace tracking
- v0.3.0 (2021-12-08): expand detect duplicate object IDs and dangling references implementation notes in DEVLOG
- v0.4.0 (2021-12-21): prepare detect duplicate object IDs and dangling references implementation notes in DEVLOG

## Next milestone
- v0.5.0: detect duplicate object IDs and dangling references
