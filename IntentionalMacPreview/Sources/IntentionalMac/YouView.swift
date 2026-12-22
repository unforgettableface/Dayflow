import SwiftUI
import AppKit
struct YouView:View {
    @ObservedObject var store:JournalStore
    @Binding var hideIdle:Bool
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:24) {
                Text("You").font(.system(size:36,weight:.medium,design:.serif))
                Text("Make your journal yours.").font(.subheadline).foregroundStyle(.secondary)
                GroupBox("Timeline") {
                    Toggle("Hide idle and system activity",isOn:$hideIdle).padding(.vertical,8)
                }
                GroupBox("Capture") {
                    VStack(alignment:.leading,spacing:10) {
                        Text("Mac · Dayflow").font(.headline)
                        Text("This preview reads your existing local Dayflow timeline. Capture, recording privacy, categories, and retention still belong to the installed Dayflow app.").font(.body).foregroundStyle(.secondary)
                        Button("Open Dayflow") { NSWorkspace.shared.openApplication(at:URL(fileURLWithPath:"/Applications/Dayflow.app"),configuration:NSWorkspace.OpenConfiguration(),completionHandler:nil) }
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,8)
                }
                GroupBox("Calendar sync") {
                    VStack(alignment:.leading,spacing:8) {
                        Text(store.syncStatus).font(.headline)
                        Text("Optional interoperability with your calendar. The existing companion manages the calendar; this app does not write to it.").foregroundStyle(.secondary)
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,8)
                }
                GroupBox("About") {
                    VStack(alignment:.leading,spacing:8) {
                        Text("Intentional for Mac · 0.1 preview")
                        Text("Built on the local Dayflow activity interface. Dayflow is MIT-licensed by Jerry Liu.").foregroundStyle(.secondary)
                        Link("Upstream Dayflow",destination:URL(string:"https://github.com/JerryZLiu/Dayflow")!)
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(.vertical,8)
                }
            }.padding(34).frame(maxWidth:640).frame(maxWidth:.infinity,alignment:.center)
        }
    }
}
