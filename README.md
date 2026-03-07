# Xcode Project Auditor

> Xcode project files silently accumulate duplicate object IDs, build files pointing at deleted objects, missing file references and source files nobody added to the target. Xcode Project Auditor parses project.pbxproj, resolves group paths against the source tree, and reports every integrity problem as text or JSON for CI.

**Stack:** Swift

**Status:** v0.15.0 development checkpoint (2026-03-07)

## Recent checkpoints
- v0.10.0 (2025-05-20): outline add CLI with JSON output, root override and exit codes implementation notes in DEVLOG
- v0.11.0 (2025-08-01): add CLI with JSON output, root override and exit codes
- v0.12.0 (2025-08-11): capture add sample Xcode project fixture and stray helper file implementation notes in DEVLOG
- v0.13.0 (2026-02-22): add sample Xcode project fixture and stray helper file
- v0.14.0 (2026-02-25): review add unit tests for parsing, duplicates and fixture audit implementation notes in DEVLOG
- v0.15.0 (2026-03-07): capture add unit tests for parsing, duplicates and fixture audit implementation notes in DEVLOG

## Next milestone
- v0.16.0: add unit tests for parsing, duplicates and fixture audit
