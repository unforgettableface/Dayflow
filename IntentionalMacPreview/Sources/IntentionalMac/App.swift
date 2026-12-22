import SwiftUI
import IntentionalMacCore
import AppKit

@main struct IntentionalMacApp: App {
    @StateObject private var store=JournalStore()
    @NSApplicationDelegateAdaptor(IntentionalAppDelegate.self) private var appDelegate
    var body: some Scene {
        WindowGroup("Intentional", id: "journal") {
            RootView(store:store)
                .frame(minWidth:820,minHeight:600)
                .task { await store.refresh() }
        }
        .defaultSize(width:1120,height:760)
        .commands {
            CommandMenu("Journal") {
                Button("Refresh Activity") { Task { await store.refresh() } }.keyboardShortcut("r")
                Button("Go to Today") { Task { await store.jumpToday() } }.keyboardShortcut("t")
            }
        }
        MenuBarExtra {
            IntentionalStatusMenu(store: store)
        } label: {
            IntentionalStatusIcon()
        }
        .menuBarExtraStyle(.menu)
    }
}
enum Destination: String, CaseIterable { case today="Today", reflect="Reflect", you="You"
    var icon:String { switch self { case .today: return "calendar.day.timeline.left"; case .reflect: return "book.closed"; case .you:return "person.crop.circle" } }
}
struct RootView: View {
    @ObservedObject var store:JournalStore
    @AppStorage("intentional.hideIdle") var hideIdle=true
    @State var page:Destination = .today
    @State var inspector=true
    var body: some View {
        HStack(spacing:0) {
            VStack(alignment:.leading,spacing:18) {
                HStack(spacing:8) {
                    if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
                       let icon = NSImage(contentsOf: url) {
                        Image(nsImage: icon).resizable().interpolation(.high).frame(width:29,height:29)
                    } else {
                        Circle().fill(AngularGradient(colors:[.purple,.blue,.mint,.orange,.pink,.purple],center:.center)).frame(width:27,height:27)
                    }
                    Text("Intentional").font(.system(size:18,weight:.semibold,design:.serif))
                }.padding(.bottom,10)
                ForEach(Destination.allCases,id:\.self) { target in
                    Button {
                        page=target
                    } label: {
                        Label(target.rawValue,systemImage:target.icon)
                            .font(.system(size:15,weight:page==target ? .semibold:.medium))
                            .frame(maxWidth:.infinity,alignment:.leading)
                            .padding(.vertical,10).padding(.horizontal,12)
                            .background(page==target ? Color.primary.opacity(0.10):Color.clear,in:RoundedRectangle(cornerRadius:10))
                    }.buttonStyle(.plain).accessibilityAddTraits(page==target ? .isSelected:[])
                }
                Spacer()
                HStack(spacing:6) { Circle().fill(store.error == nil && store.lastRead != nil ? Color.green:Color.gray).frame(width:7,height:7); Text(store.fixture ? "Sample journal":"Mac activity").font(.caption) }.foregroundStyle(.secondary)
                Text("Preview 0.1").font(.caption2).foregroundStyle(.tertiary)
            }.padding(20).frame(width:190).background(.regularMaterial)
            Divider()
            Group {
                switch page {
                case .today: TodayView(store:store,hideIdle:hideIdle,inspector:$inspector)
                case .reflect: ReflectView(store:store)
                case .you: YouView(store:store,hideIdle:$hideIdle)
                }
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
        }.background(Color(nsColor:.windowBackgroundColor))
    }
}
