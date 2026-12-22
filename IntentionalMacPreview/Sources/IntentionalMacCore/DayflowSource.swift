import Foundation
public enum SourceError: LocalizedError {
    case unavailable, commandFailed, invalidData
    public var errorDescription: String? {
        switch self { case .unavailable: return "Dayflow's local CLI isn't available."; case .commandFailed: return "The local activity source could not be read."; case .invalidData: return "The local source returned an unsupported or incomplete record." }
    }
}
public struct DayflowSource: Sendable {
    public let executable: URL
    public init(executable: URL = URL(fileURLWithPath:"/Applications/Dayflow.app/Contents/Helpers/dayflow")) { self.executable = executable }
    private func command(_ args: [String]) throws -> Data {
        guard FileManager.default.isExecutableFile(atPath: executable.path) else { throw SourceError.unavailable }
        let process = Process()
        process.executableURL = executable; process.arguments = args
        let pipe = Pipe(); process.standardOutput = pipe; process.standardError = FileHandle.nullDevice
        try process.run()
        let timeout = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now()+8, execute: timeout)
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit(); timeout.cancel()
        guard process.terminationStatus == 0 else { throw SourceError.commandFailed }
        return data
    }
    public static func decodeSnapshot(_ data: Data, day: String) throws -> Snapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer(); let s = try container.decode(String.self)
            let iso = ISO8601DateFormatter(); iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let d = iso.date(from: s) { return d }
            iso.formatOptions = [.withInternetDateTime]
            guard let date = iso.date(from:s) else { throw SourceError.invalidData }; return date
        }
        let snapshot = try decoder.decode(Snapshot.self, from:data)
        guard snapshot.schema_version == 1, snapshot.date == day, TimeZone(identifier:snapshot.time_zone) != nil,
              snapshot.cards.allSatisfy({ $0.id > 0 && $0.start < $0.end }) else { throw SourceError.invalidData }
        return snapshot
    }
    public func status() throws -> SourceStatus {
        let status = try JSONDecoder().decode(SourceStatus.self,from:command(["status","--json"]))
        guard status.schema_version == 1, TimeZone(identifier:status.time_zone) != nil,
              Self.date(status.today, zone:status.time_zone) != nil else { throw SourceError.invalidData }
        return status
    }
    public func categories() throws -> [Category] { try JSONDecoder().decode(CategoryList.self,from:command(["categories","--json"])).categories }
    public func snapshot(day: String) throws -> Snapshot { try Self.decodeSnapshot(command(["timeline",day,"--json"]), day:day) }
    public static func date(_ day: String, zone: String) -> Date? {
        let f = formatter(zone); let d = f.date(from:day); guard let d, f.string(from:d) == day else { return nil }; return d
    }
    public static func dateString(_ date: Date, zone: String) -> String { formatter(zone).string(from:date) }
    private static func formatter(_ zone: String) -> DateFormatter {
        let f=DateFormatter(); f.calendar=Calendar(identifier:.gregorian); f.locale=Locale(identifier:"en_US_POSIX"); f.timeZone=TimeZone(identifier:zone) ?? .current; f.dateFormat="yyyy-MM-dd"; return f
    }
    public static func offset(_ day: String, by days: Int, zone: String) -> String? {
        guard let date=date(day,zone:zone) else { return nil }
        var cal = Calendar(identifier:.gregorian); cal.timeZone=TimeZone(identifier:zone) ?? .current
        return cal.date(byAdding:.day,value:days,to:date).map { dateString($0,zone:zone) }
    }
}
