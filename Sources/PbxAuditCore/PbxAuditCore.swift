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
