# Xcode Project Auditor

> Xcode project files silently accumulate duplicate object IDs, build files pointing at deleted objects, missing file references and source files nobody added to the target. Xcode Project Auditor parses project.pbxproj, resolves group paths against the source tree, and reports every integrity problem as text or JSON for CI.

**Stack:** Swift

**Status:** v0.18.0 development checkpoint (2026-09-13)

## Recent checkpoints
- v0.13.0 (2026-02-22): add sample Xcode project fixture and stray helper file
- v0.14.0 (2026-02-25): review add unit tests for parsing, duplicates and fixture audit implementation notes in DEVLOG
- v0.15.0 (2026-03-07): capture add unit tests for parsing, duplicates and fixture audit implementation notes in DEVLOG
- v0.16.0 (2026-05-01): add unit tests for parsing, duplicates and fixture audit
- v0.17.0 (2026-09-01): harden object scanner for quoted braces and escaped values
- v0.18.0 (2026-09-13): review skip asset catalogs and sort findings deterministically implementation notes in DEVLOG

## Next milestone
- v0.19.0: skip asset catalogs and sort findings deterministically
