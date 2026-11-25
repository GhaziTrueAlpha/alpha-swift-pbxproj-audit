import XCTest
@testable import PbxAuditCore

final class PbxAuditCoreTests: XCTestCase {
    private func fixturesRoot() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures")
    }

    private func fixtureURL(_ name: String) -> URL {
        fixturesRoot().appendingPathComponent(name)
    }

    func testParserExtractsObjectsAndLineNumbers() {
        let text = "objects = {\n\tA10000000000000000000001 = {isa = PBXBuildFile; fileRef = A10000000000000000000002; };\n\tA10000000000000000000002 = {isa = PBXFileReference; path = a.swift; sourceTree = \"<group>\"; };\n};\n"
        let parsed = PbxParser.parseObjects(text)
        XCTAssertEqual(parsed.objects.count, 2)
        XCTAssertEqual(parsed.objects[0].isa, "PBXBuildFile")
        XCTAssertEqual(parsed.objects[0].line, 2)
        XCTAssertEqual(PbxParser.value(forKey: "path", in: parsed.objects[1].body), "a.swift")
        XCTAssertTrue(parsed.duplicates.isEmpty)
    }

    func testDuplicateIDsAreReported() {
        let text = "objects = {\n\tA10000000000000000000001 = {isa = PBXGroup; children = (); };\n\tA10000000000000000000001 = {isa = PBXGroup; children = (); };\n};\n"
        let parsed = PbxParser.parseObjects(text)
        XCTAssertEqual(parsed.duplicates.count, 1)
        XCTAssertEqual(parsed.duplicates[0].id, "A10000000000000000000001")
        XCTAssertEqual(parsed.duplicates[0].line, 3)
    }

    func testFixtureAuditFindsDanglingReferenceMissingFileAndOrphan() {
        let project = fixtureURL("Sample.xcodeproj/project.pbxproj")
        XCTAssertTrue(FileManager.default.fileExists(atPath: project.path), "fixture missing at \(project.path)")
        let report = Auditor.audit(projectFile: project, rootDir: fixturesRoot())
        let rules = report.findings.map { $0.rule }
        XCTAssertTrue(rules.contains("DANGLING_ID"), "expected dangling id, got \(rules)")
        XCTAssertTrue(rules.contains("MISSING_FILE"), "expected missing file, got \(rules)")
        XCTAssertTrue(rules.contains("ORPHAN_FILE"), "expected orphan file, got \(rules)")
        XCTAssertFalse(report.findings.contains { $0.rule == "MISSING_FILE" && $0.message.contains("main.swift") })
        XCTAssertFalse(report.findings.contains { $0.rule == "MISSING_FILE" && $0.message.contains("Sample.app") })
        XCTAssertGreaterThan(report.errorCount, 0)
    }

    func testOrphanScanCanBeDisabled() {
        let report = Auditor.audit(projectFile: fixtureURL("Sample.xcodeproj/project.pbxproj"), rootDir: fixturesRoot(), checkOrphans: false)
        XCTAssertFalse(report.findings.contains { $0.rule == "ORPHAN_FILE" })
    }

    func testIDListParsesMultilineArrays() {
        let body = "{isa = PBXGroup; children = (\n\t\tA10000000000000000000001, /* App */\n\t\tA10000000000000000000002,\n\t); };"
        XCTAssertEqual(PbxParser.idList(forKey: "children", in: body), ["A10000000000000000000001", "A10000000000000000000002"])
    }

    func testQuotedPathsWithBracesDoNotBreakObjectScan() {
        let text = "objects = {\n\tA1000000000000000000000A = {isa = PBXFileReference; path = \"Weird } Name.swift\"; sourceTree = \"<group>\"; };\n\tA1000000000000000000000B = {isa = PBXGroup; children = (A1000000000000000000000A, ); sourceTree = \"<group>\"; };\n};\n"
        let parsed = PbxParser.parseObjects(text)
        XCTAssertEqual(parsed.objects.count, 2)
        XCTAssertEqual(PbxParser.value(forKey: "path", in: parsed.objects[0].body), "Weird } Name.swift")
        XCTAssertEqual(parsed.objects[1].isa, "PBXGroup")
    }
}
