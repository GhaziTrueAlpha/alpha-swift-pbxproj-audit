import Foundation
import PbxAuditCore

func fail(_ message: String, code: Int32) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(code)
}

let usage = "usage: pbxaudit <project.pbxproj | Project.xcodeproj> [--root DIR] [--json]"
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

let report = Auditor.audit(projectFile: projectURL, rootDir: rootURL)
if asJSON {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    if let data = try? encoder.encode(report), let text = String(data: data, encoding: .utf8) {
        print(text)
    } else {
        fail("failed to encode JSON report", code: 2)
    }
} else {
    for finding in report.findings {
        let loc = finding.line.map { ":\($0)" } ?? ""
        print("\(finding.severity.uppercased()) \(finding.rule)\(loc) \(finding.message)")
    }
    print("objects: \(report.objectCount), file references: \(report.fileReferenceCount)")
}
exit(report.errorCount > 0 ? 1 : 0)
