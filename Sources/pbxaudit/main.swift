import Foundation
import PbxAuditCore

func fail(_ message: String, code: Int32) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(code)
}

let usage = "usage: pbxaudit <project.pbxproj | Project.xcodeproj> [--root DIR] [--json] [--no-orphans]"
let args = Array(CommandLine.arguments.dropFirst())
if args.contains("--help") || args.contains("-h") {
    print(usage)
    exit(0)
}
if args.isEmpty {
    fail(usage, code: 2)
}

var target = ""
var rootOverride: String?
var asJSON = false
var checkOrphans = true
var idx = 0
while idx < args.count {
    let arg = args[idx]
    switch arg {
    case "--root":
        idx += 1
        guard idx < args.count else { fail("--root needs a directory", code: 2) }
        rootOverride = args[idx]
    case "--json":
        asJSON = true
    case "--no-orphans":
        checkOrphans = false
    default:
        if arg.hasPrefix("-") {
            fail("unknown option: \(arg)", code: 2)
        }
        if !target.isEmpty {
            fail("unexpected argument: \(arg)", code: 2)
        }
        target = arg
    }
    idx += 1
}
if target.isEmpty { fail(usage, code: 2) }

let rawURL = URL(fileURLWithPath: target).standardizedFileURL
let projectURL: URL
let rootURL: URL
if rawURL.pathExtension == "xcodeproj" {
    projectURL = rawURL.appendingPathComponent("project.pbxproj")
    rootURL = rootOverride.map { URL(fileURLWithPath: $0).standardizedFileURL } ?? rawURL.deletingLastPathComponent()
} else {
    projectURL = rawURL
    rootURL = rootOverride.map { URL(fileURLWithPath: $0).standardizedFileURL } ?? rawURL.deletingLastPathComponent().deletingLastPathComponent()
}
var isDir: ObjCBool = false
if !FileManager.default.fileExists(atPath: projectURL.path, isDirectory: &isDir) || isDir.boolValue {
    fail("project file not found: \(projectURL.path)", code: 2)
}

let report = Auditor.audit(projectFile: projectURL, rootDir: rootURL, checkOrphans: checkOrphans)
if asJSON {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    if let data = try? encoder.encode(report), let text = String(data: data, encoding: .utf8) {
        print(text)
    } else {
        fail("failed to encode JSON report", code: 2)
    }
} else {
    let rootPath = rootURL.path.hasSuffix("/") ? rootURL.path : rootURL.path + "/"
    let shownProject = projectURL.path.hasPrefix(rootPath) ? String(projectURL.path.dropFirst(rootPath.count)) : projectURL.path
    for finding in report.findings {
        let loc = finding.line.map { ":\($0)" } ?? ""
        print("\(shownProject)\(loc): \(finding.severity.uppercased()) \(finding.rule) \(finding.message)")
    }
    print("audited \(report.objectCount) object(s) and \(report.fileReferenceCount) file reference(s): \(report.errorCount) error(s), \(report.warningCount) warning(s)")
}
exit(report.errorCount > 0 ? 1 : 0)
