# Xcode Project Auditor

> Xcode project files silently accumulate duplicate object IDs, build files pointing at deleted objects, missing file references and source files nobody added to the target. Xcode Project Auditor parses project.pbxproj, resolves group paths against the source tree, and reports every integrity problem as text or JSON for CI.

**Stack:** Swift

**Status:** v0.12.0 development checkpoint (2025-08-11)

## Recent checkpoints
- v0.7.0 (2023-03-17): capture detect orphan source files on disk outside the project implementation notes in DEVLOG
- v0.8.0 (2023-03-29): expand detect orphan source files on disk outside the project implementation notes in DEVLOG
- v0.9.0 (2025-05-15): detect orphan source files on disk outside the project
- v0.10.0 (2025-05-20): outline add CLI with JSON output, root override and exit codes implementation notes in DEVLOG
- v0.11.0 (2025-08-01): add CLI with JSON output, root override and exit codes
- v0.12.0 (2025-08-11): capture add sample Xcode project fixture and stray helper file implementation notes in DEVLOG

## Next milestone
- v0.13.0: add sample Xcode project fixture and stray helper file
