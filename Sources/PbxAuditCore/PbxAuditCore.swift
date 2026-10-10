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
            var inQuote = false
            while p < chars.count {
                let c = chars[p]
                if inQuote {
                    if c == "\\" { p += 2; continue }
                    if c == "\"" { inQuote = false }
                } else if c == "\"" {
                    inQuote = true
                } else if c == "{" {
                    depth += 1
                } else if c == "}" {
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
        let pattern = "\\b" + NSRegularExpression.escapedPattern(for: key) + "\\s*=\\s*(\"(?:[^\"\\\\]|\\\\.)*\"|[^;\\s]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = body as NSString
        guard let m = regex.firstMatch(in: body, range: NSRange(location: 0, length: ns.length)) else { return nil }
        var raw = ns.substring(with: m.range(at: 1))
        if raw.hasPrefix("\"") && raw.hasSuffix("\"") && raw.count >= 2 {
            raw = String(raw.dropFirst().dropLast())
            raw = raw.replacingOccurrences(of: "\\\"", with: "\"").replacingOccurrences(of: "\\\\", with: "\\")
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
    private static func join(_ base: String, _ rel: String) -> String {
        if rel.hasPrefix("/") { return rel }
        if rel.isEmpty { return base }
        if base.hasSuffix("/") { return base + rel }
        return base + "/" + rel
    }

    private static func displayPath(_ full: String, _ root: URL) -> String {
        let std = URL(fileURLWithPath: full).standardizedFileURL.path
        let rootPath = root.standardizedFileURL.path
        if std.hasPrefix(rootPath + "/") {
            return String(std.dropFirst(rootPath.count + 1))
        }
        return std
    }

    public static func audit(projectFile: URL, rootDir: URL, checkOrphans: Bool = true) -> AuditReport {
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
        var groupDir: [String: String] = [:]
        var parentOf: [String: String] = [:]
        for obj in objects {
            for child in PbxParser.idList(forKey: "children", in: obj.body) {
                parentOf[child] = obj.id
            }
        }
        let projectObj = objects.first { $0.isa == "PBXProject" }
        if let mainGroupID = projectObj.flatMap({ PbxParser.value(forKey: "mainGroup", in: $0.body) }) {
            var stack: [(String, String)] = [(mainGroupID, rootDir.path)]
            var visited = Set<String>()
            while let (gid, parentPath) = stack.popLast() {
                if !visited.insert(gid).inserted { continue }
                guard let group = byId[gid], group.isa == "PBXGroup" || group.isa == "PBXVariantGroup" else { continue }
                let own = PbxParser.value(forKey: "path", in: group.body)
                let tree = PbxParser.value(forKey: "sourceTree", in: group.body) ?? "<group>"
                let dir: String
                if tree == "<absolute>", let own = own {
                    dir = own
                } else if tree == "SOURCE_ROOT" {
                    dir = join(rootDir.path, own ?? "")
                } else {
                    dir = join(parentPath, own ?? "")
                }
                groupDir[gid] = dir
                for child in PbxParser.idList(forKey: "children", in: group.body) {
                    stack.append((child, dir))
                }
            }
        }
        var resolvedRefs = Set<String>()
        var refCount = 0
        for obj in objects where obj.isa == "PBXFileReference" {
            refCount += 1
            guard let rawPath = PbxParser.value(forKey: "path", in: obj.body) ?? PbxParser.value(forKey: "name", in: obj.body) else { continue }
            let tree = PbxParser.value(forKey: "sourceTree", in: obj.body) ?? "<group>"
            if tree == "BUILT_PRODUCTS_DIR" || tree == "SDKROOT" || tree == "DEVELOPER_DIR" { continue }
            var full: String
            if tree == "<absolute>" {
                full = rawPath
            } else if tree == "SOURCE_ROOT" {
                full = join(rootDir.path, rawPath)
            } else {
                let base = parentOf[obj.id].flatMap { groupDir[$0] } ?? rootDir.path
                full = join(base, rawPath)
            }
            let std = URL(fileURLWithPath: full).standardizedFileURL.path
            resolvedRefs.insert(std)
            if !FileManager.default.fileExists(atPath: std) {
                findings.append(Finding(rule: "MISSING_FILE", severity: "error", message: "file reference \(rawPath) resolves to \(displayPath(full, rootDir)) which does not exist", line: obj.line))
            }
        }
        if checkOrphans {
            findings.append(contentsOf: scanOrphans(rootDir: rootDir, resolvedRefs: resolvedRefs))
        }
        findings.sort { a, b in
            if a.severity != b.severity { return a.severity == "error" }
            let la = a.line ?? Int.max
            let lb = b.line ?? Int.max
            if la != lb { return la < lb }
            return a.rule < b.rule
        }
        return AuditReport(projectFile: projectFile.path, objectCount: objects.count, fileReferenceCount: refCount, findings: findings)
    }

    private static func scanOrphans(rootDir: URL, resolvedRefs: Set<String>) -> [Finding] {
        var findings: [Finding] = []
        let exts: Set<String> = ["swift", "m", "mm", "c", "cc", "cpp", "h", "hpp", "storyboard", "xib", "xcassets", "plist", "strings", "metal", "json", "entitlements"]
        let fm = FileManager.default
        let rootURL = rootDir.standardizedFileURL
        guard let en = fm.enumerator(at: rootURL, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else {
            return findings
        }
        for case let url as URL in en {
            let vals = try? url.resourceValues(forKeys: [.isDirectoryKey])
            let isDir = vals?.isDirectory ?? url.hasDirectoryPath
            let path = url.standardizedFileURL.path
            let rel = path.hasPrefix(rootURL.path) ? String(path.dropFirst(rootURL.path.count)) : path
            if rel.contains(".xcodeproj") || rel.contains("/.git") || rel.contains("/.build") || rel.contains("/DerivedData") {
                en.skipDescendants()
                continue
            }
            let ext = url.pathExtension.lowercased()
            if isDir {
                if ext == "xcassets" {
                    if !resolvedRefs.contains(path) {
                        findings.append(Finding(rule: "ORPHAN_FILE", severity: "warning", message: "asset catalog on disk is not referenced by the project: \(rel)"))
                    }
                    en.skipDescendants()
                }
                continue
            }
            if exts.contains(ext) && !resolvedRefs.contains(path) {
                findings.append(Finding(rule: "ORPHAN_FILE", severity: "warning", message: "file on disk is not referenced by the project: \(rel)"))
            }
        }
        return findings
    }
}
