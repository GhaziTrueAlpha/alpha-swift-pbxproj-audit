import Foundation

public struct Finding: Codable, Equatable {
    public let rule: String
    public let severity: String
    public let message: String
    public let line: Int?

    public init(rule: String, severity: String, message: String, line: Int? = nil) {
        self.rule = rule
        self.severity = severity
        self.message = message
        self.line = line
    }
}

public struct AuditReport: Codable {
    public let projectFile: String
    public let objectCount: Int
    public let fileReferenceCount: Int
    public let findings: [Finding]

    public var errorCount: Int { findings.filter { $0.severity == "error" }.count }
    public var warningCount: Int { findings.filter { $0.severity == "warning" }.count }
}

public struct PbxObject {
    public let id: String
    public let isa: String
    public let body: String
    public let line: Int
}

public enum PbxParser {
    public static func lineIndex(for offset: Int, newlines: [Int]) -> Int {
        var lo = 0
        var hi = newlines.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if newlines[mid] < offset { lo = mid + 1 } else { hi = mid }
        }
        return lo + 1
    }

    public static func parseObjects(_ text: String) -> (objects: [PbxObject], duplicates: [(id: String, line: Int)]) {
        let chars = Array(text)
        var newlines: [Int] = []
        for (idx, ch) in chars.enumerated() where ch == "\n" { newlines.append(idx) }
        let marker = Array("objects = {")
        var start = -1
        var i = 0
        while i + marker.count <= chars.count {
            if chars[i] == "o" && Array(chars[i..<(i + marker.count)]) == marker {
                start = i + marker.count
                break
            }
            i += 1
        }
        guard start >= 0 else { return ([], []) }
        var objects: [PbxObject] = []
        var duplicates: [(id: String, line: Int)] = []
        var seen = Set<String>()
        var p = start
        while p < chars.count {
            if chars[p].isWhitespace { p += 1; continue }
            if chars[p] == "/" && p + 1 < chars.count && chars[p + 1] == "*" {
                p += 2
                while p + 1 < chars.count && !(chars[p] == "*" && chars[p + 1] == "/") { p += 1 }
                p = min(chars.count, p + 2)
                continue
            }
            if chars[p] == "}" { break }
            let idStart = p
            while p < chars.count && chars[p].isHexDigit { p += 1 }
            let id = String(chars[idStart..<p])
            if id.count != 24 { p += 1; continue }
            while p < chars.count && chars[p] != "=" && chars[p] != "}" && chars[p] != "\n" { p += 1 }
            guard p < chars.count, chars[p] == "=" else { continue }
            p += 1
            while p < chars.count && chars[p].isWhitespace { p += 1 }
            guard p < chars.count, chars[p] == "{" else { continue }
            let bodyStart = p
            var depth = 0
            while p < chars.count {
                let c = chars[p]
                if c == "{" { depth += 1 }
                else if c == "}" {
                    depth -= 1
                    if depth == 0 { p += 1; break }
                }
                p += 1
            }
            let body = String(chars[bodyStart..<min(p, chars.count)])
            let line = lineIndex(for: idStart, newlines: newlines)
            if !seen.insert(id).inserted { duplicates.append((id: id, line: line)) }
            let isa = value(forKey: "isa", in: body) ?? "Unknown"
            objects.append(PbxObject(id: id, isa: isa, body: body, line: line))
        }
        return (objects, duplicates)
    }

    public static func value(forKey key: String, in body: String) -> String? {
        let pattern = "\\b" + NSRegularExpression.escapedPattern(for: key) + "\\s*=\\s*(\"[^\"]*\"|[^;\\s]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = body as NSString
        guard let m = regex.firstMatch(in: body, range: NSRange(location: 0, length: ns.length)) else { return nil }
        var raw = ns.substring(with: m.range(at: 1))
        if raw.hasPrefix("\"") && raw.hasSuffix("\"") && raw.count >= 2 {
            raw = String(raw.dropFirst().dropLast())
        }
        return raw
    }

    public static func idList(forKey key: String, in body: String) -> [String] {
        let pattern = "\\b" + NSRegularExpression.escapedPattern(for: key) + "\\s*=\\s*\\(([^)]*)\\)"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return [] }
        let ns = body as NSString
        guard let m = regex.firstMatch(in: body, range: NSRange(location: 0, length: ns.length)) else { return [] }
        let inner = ns.substring(with: m.range(at: 1))
        return allHexIDs(in: inner)
    }

    public static func allHexIDs(in value: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: "\\b[0-9A-Fa-f]{24}\\b") else { return [] }
        let ns = value as NSString
        return regex.matches(in: value, range: NSRange(location: 0, length: ns.length)).map { ns.substring(with: $0.range) }
    }
}

public struct Auditor {
    public static func audit(projectFile: URL, rootDir: URL) -> AuditReport {
        _ = rootDir
        var findings: [Finding] = []
        let text = (try? String(contentsOf: projectFile, encoding: .utf8)) ?? ""
        if text.isEmpty {
            findings.append(Finding(rule: "UNREADABLE_PROJECT", severity: "error", message: "project file is missing, empty or not UTF-8"))
            return AuditReport(projectFile: projectFile.path, objectCount: 0, fileReferenceCount: 0, findings: findings)
        }
        let parsed = PbxParser.parseObjects(text)
        let objects = parsed.objects
        var byId: [String: PbxObject] = [:]
        for obj in objects where byId[obj.id] == nil { byId[obj.id] = obj }
        for dup in parsed.duplicates {
            findings.append(Finding(rule: "DUPLICATE_ID", severity: "error", message: "object ID \(dup.id) is defined more than once", line: dup.line))
        }
        let refKeys = ["fileRef", "mainGroup", "productRefGroup"]
        let listKeys = ["children", "files", "buildPhases", "targets", "dependencies", "packageProductDependencies"]
        var reported = Set<String>()
        for obj in objects {
            var refs: [String] = []
            for key in refKeys {
                if let v = PbxParser.value(forKey: key, in: obj.body) {
                    refs.append(contentsOf: PbxParser.allHexIDs(in: v))
                }
            }
            for key in listKeys {
                refs.append(contentsOf: PbxParser.idList(forKey: key, in: obj.body))
            }
            for ref in refs where byId[ref] == nil {
                let marker = obj.id + ":" + ref
                if reported.insert(marker).inserted {
                    findings.append(Finding(rule: "DANGLING_ID", severity: "error", message: "\(obj.isa) references missing object \(ref)", line: obj.line))
                }
            }
        }
        let refCount = objects.filter { $0.isa == "PBXFileReference" }.count
        return AuditReport(projectFile: projectFile.path, objectCount: objects.count, fileReferenceCount: refCount, findings: findings)
    }
}
