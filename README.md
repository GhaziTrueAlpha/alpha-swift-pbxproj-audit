# Xcode Project Auditor

> Xcode project files silently accumulate duplicate object IDs, build files pointing at deleted objects, missing file references and source files nobody added to the target. Xcode Project Auditor parses project.pbxproj, resolves group paths against the source tree, and reports every integrity problem as text or JSON for CI.

**Stack:** Swift

**Status:** v0.10.0 development checkpoint (2025-05-20)

## Recent checkpoints
- v0.5.0 (2022-10-13): detect duplicate object IDs and dangling references
- v0.6.0 (2023-03-14): resolve group paths and flag missing file references
- v0.7.0 (2023-03-17): capture detect orphan source files on disk outside the project implementation notes in DEVLOG
- v0.8.0 (2023-03-29): expand detect orphan source files on disk outside the project implementation notes in DEVLOG
- v0.9.0 (2025-05-15): detect orphan source files on disk outside the project
- v0.10.0 (2025-05-20): outline add CLI with JSON output, root override and exit codes implementation notes in DEVLOG

## Next milestone
- v0.11.0: add CLI with JSON output, root override and exit codes
