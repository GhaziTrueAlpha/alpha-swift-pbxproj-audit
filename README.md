# Xcode Project Auditor

Xcode project files silently accumulate duplicate object IDs, build files pointing at deleted objects, missing file references and source files nobody added to the target. Xcode Project Auditor parses project.pbxproj, resolves group paths against the source tree, and reports every integrity problem as text or JSON for CI.

**Stack:** Swift  
**Edition:** Public  
**Maintainer:** Alpha Insiders

## Features
- Brace-tracking pbxproj object scanner that tolerates comments, quoted values and multiline bodies
- Duplicate ID and dangling reference detection across fileRef, children, files, buildPhases and targets
- Group tree path resolution with sourceTree handling, missing file reference checks and orphan source file scanning
- Text and JSON output, --root override, --no-orphans switch and XCTest coverage against a bundled fixture project

## Quick start
```bash
Run swift run pbxaudit Fixtures/Sample.xcodeproj, or swift run pbxaudit Fixtures/Sample.xcodeproj/project.pbxproj --json. Add --no-orphans to skip the disk scan. Run swift test to execute parser and fixture audit assertions.
```

## Project layout
- `CHANGELOG.md`
- `Fixtures/App/Helper.swift`
- `Fixtures/App/main.swift`
- `Fixtures/Sample.xcodeproj/project.pbxproj`
- `LICENSE`
- `Package.swift`
- `README.md`
- `Sources/PbxAuditCore/PbxAuditCore.swift`
- `Sources/pbxaudit/main.swift`
- `Tests/PbxAuditCoreTests/PbxAuditCoreTests.swift`
- `VERSION`
- `docs/DEVLOG.md`

## Versioning
This repository follows a versioned commit timeline: each commit in the history records a concrete milestone, starting from 0.1.0 up to v1.0.0. See `CHANGELOG.md` for the full release timeline.

## License
MIT © 2026 Alpha Insiders
