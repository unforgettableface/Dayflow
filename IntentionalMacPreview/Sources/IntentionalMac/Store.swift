import SwiftUI
import IntentionalMacCore

@MainActor final class JournalStore: ObservableObject {
    @Published var cards: [Activity] = []
    @Published var weekCards: [Activity] = []
    @Published var currentDay = ""
    @Published var selectedDay = ""
    @Published var zone = TimeZone.current.identifier
    @Published var colors: [String:String] = [:]
    @Published var loading = false
    @Published var error: String?
    @Published var weekError: String?
    @Published var weekLoading = false
    @Published var lastRead: Date?
    @Published var selectedID: Int?
    let fixture = CommandLine.arguments.contains("--fixture")
    private var generation = UUID()
    private var weekGeneration = UUID()
    func refresh() async {
        let token = UUID(); generation = token; loading = true; error = nil
        if fixture {
            currentDay=Fixture.day; selectedDay=Fixture.day; cards=Fixture.records(); loading=false; lastRead=Date(); return
        }
        let requested = selectedDay
        do {
            let value = try await Task.detached(priority:.userInitiated) {
                let s=DayflowSource(); let status=try s.status()
                let target=requested.isEmpty ? status.today : min(requested,status.today)
                let snapshot=try s.snapshot(day:target)
                return (status,target,snapshot.cards,(try? s.categories()) ?? [])
            }.value
            guard generation == token else { return }
            currentDay=value.0.today; selectedDay=value.1; zone=value.0.time_zone; cards=value.2
            colors=value.3.reduce(into:[:]) { $0[$1.name]=$1.color_hex }; lastRead=Date()
            if !cards.contains(where:{$0.id==selectedID}) { selectedID=nil }
        } catch {
            guard generation == token else { return }
            self.error=error.localizedDescription
        }
        if generation == token { loading=false }
    }
    func adjacent(_ d:Int) async {
        guard let day = DayflowSource.offset(selectedDay,by:d,zone:zone), day <= currentDay, day != selectedDay else { return }
        selectedDay=day; selectedID=nil; cards=[]; weekCards=[]; lastRead=nil
        await refresh()
    }
    func jumpToday() async {
        selectedDay=currentDay; selectedID=nil; cards=[]; weekCards=[]; lastRead=nil; await refresh()
    }
    func loadWeek() async {
        let token = UUID(); weekGeneration=token; weekLoading=true; weekError=nil
        if fixture { weekCards=cards; weekLoading=false; return }
        let day=selectedDay, tz=zone
        do {
            let records=try await Task.detached(priority:.utility) {
                let source=DayflowSource()
                return try (-6...0).compactMap { DayflowSource.offset(day,by:$0,zone:tz) }.flatMap { try source.snapshot(day:$0).cards }
            }.value
            if weekGeneration == token { weekCards=records }
        } catch { if weekGeneration == token { weekError=error.localizedDescription; weekCards=[] } }
        if weekGeneration == token { weekLoading=false }
    }
    func time(_ date:Date)->String {
        let f=DateFormatter(); f.timeZone=TimeZone(identifier:zone); f.timeStyle = .short; return f.string(from:date)
    }
    var dayTitle:String {
        if selectedDay==currentDay { return "Today" }
        guard let date=DayflowSource.date(selectedDay,zone:zone) else { return "Your day" }
        let f=DateFormatter(); f.timeZone=TimeZone(identifier:zone); f.dateFormat="EEEE"; return f.string(from:date)
    }
    var dateLabel:String {
        guard let date=DayflowSource.date(selectedDay,zone:zone) else { return " " }
        let f=DateFormatter(); f.timeZone=TimeZone(identifier:zone); f.dateFormat="MMMM d, yyyy"; return f.string(from:date)
    }
    func tint(_ category:String)->Color {
        if let val=colors[category],let n=Int(val.trimmingCharacters(in:CharacterSet(charactersIn:"#")),radix:16) {
            return Color(red:Double((n>>16)&255)/255,green:Double((n>>8)&255)/255,blue:Double(n&255)/255)
        }
        switch category.lowercased() {
        case "engineering / product": return .indigo
        case "research & strategy": return .cyan
        case "communication": return .pink
        case "personal": return .mint
        case "study": return .purple
        case "distraction": return .orange
        default: return .secondary
        }
    }
    var syncStatus:String {
        if fixture { return "Preview data only" }
        let file=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/IntentionalDayflowSync/receipt.json")
        guard let data=try? Data(contentsOf:file),let value=try? JSONSerialization.jsonObject(with:data) as? [String:Any],
            let status=value["status"] as? String, status=="synced",let dateString=value["checked_at"] as? String,let date=ISO8601DateFormatter().date(from:dateString) else { return "Calendar companion not confirmed" }
        return Date().timeIntervalSince(date)<240 ? "Calendar companion active" : "Calendar companion: last synced "+time(date)
    }
}
