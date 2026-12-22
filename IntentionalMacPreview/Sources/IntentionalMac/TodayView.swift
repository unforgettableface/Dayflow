import SwiftUI
import IntentionalMacCore

struct TodayView: View {
    @ObservedObject var store:JournalStore
    let hideIdle:Bool
    @Binding var inspector:Bool
    var records:[Activity] { Journal.visible(store.cards,hideIdle:hideIdle) }
    var body: some View {
        HStack(spacing:0) {
            VStack(alignment:.leading,spacing:0) {
                HStack {
                    VStack(alignment:.leading,spacing:5) {
                        Text(store.dayTitle).font(.system(size:36,weight:.medium,design:.serif))
                        Text(store.dateLabel).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { Task { await store.adjacent(-1) } } label:{Image(systemName:"chevron.left")}.buttonStyle(.borderless).help("Previous day").disabled(store.selectedDay.isEmpty)
                    Button { Task { await store.adjacent(1) } } label:{Image(systemName:"chevron.right")}.buttonStyle(.borderless).help("Next day").disabled(store.selectedDay>=store.currentDay)
                    Button { Task { await store.jumpToday() } } label:{Image(systemName:"calendar")}.buttonStyle(.borderless).help("Today")
                    Button { Task { await store.refresh() } } label:{Image(systemName:"arrow.clockwise")}.buttonStyle(.borderless).help("Refresh")
                    Button { inspector.toggle() } label:{Image(systemName:"sidebar.right")}.buttonStyle(.borderless).help("Toggle activity details")
                }.padding(28)
                HStack(alignment:.center,spacing:10) {
                    Label("Mac · "+Journal.duration(Journal.unionSeconds(Journal.visible(store.cards,hideIdle:true))),systemImage:"laptopcomputer")
                        .font(.subheadline.weight(.semibold)).padding(.horizontal,12).padding(.vertical,7).background(.thinMaterial,in:Capsule())
                    Text("Actual activity").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    if store.loading { ProgressView().controlSize(.small) }
                }.padding(.horizontal,28).padding(.bottom,14)
                if let error=store.error { Label(error,systemImage:"exclamationmark.triangle").font(.caption).foregroundStyle(.orange).padding(.horizontal,28) }
                Divider().padding(.horizontal,28)
                ScrollView {
                    if records.isEmpty {
                        ContentUnavailableView("No recorded activity",systemImage:"clock",description:Text(store.error == nil ? "Your Mac activity will appear here as it is recorded." : "Refresh once the activity source is available.")).padding(30)
                    } else {
                        VStack(spacing:2) {
                            ForEach(records) { card in
                                MomentRow(card:card,tint:store.tint(card.category),time:store.time(card.start),selected:store.selectedID==card.id) {
                                    store.selectedID=card.id; inspector=true
                                }
                            }
                        }.padding(.horizontal,28).padding(.vertical,16)
                    }
                }
                HStack { Text("Observed on Mac · Dayflow").font(.caption2).foregroundStyle(.secondary); Spacer(); Text(store.fixture ? "Sample data":store.lastRead.map{"Updated "+store.time($0)} ?? "Not read yet").font(.caption2).foregroundStyle(.secondary) }.padding(.horizontal,28).padding(.vertical,12)
            }.frame(maxWidth:.infinity)
            if inspector {
                Divider()
                DetailPanel(store:store,card:records.first(where:{$0.id==store.selectedID}),close:{inspector=false})
                    .frame(minWidth:240,idealWidth:280,maxWidth:310)
                    .background(.thinMaterial)
            }
        }
    }
}
struct MomentRow:View {
    let card:Activity; let tint:Color; let time:String; let selected:Bool; let action:()->Void
    var body:some View {
        Button(action:action) {
            HStack(alignment:.center,spacing:16) {
                Text(time).font(.system(.caption,design:.monospaced)).foregroundStyle(.secondary).frame(width:72,alignment:.trailing)
                ZStack {
                    Rectangle().fill(tint.opacity(0.14)).frame(width:1).frame(maxHeight:.infinity)
                    Circle().fill(tint.opacity(0.3)).frame(width:32,height:32).blur(radius:10)
                    Circle().fill(tint).frame(width:9,height:9)
                }.frame(width:22)
                VStack(alignment:.leading,spacing:5) {
                    Text(card.title).font(.system(size:17,weight:.medium)).foregroundStyle(.primary).fixedSize(horizontal:false,vertical:true)
                    Text(card.category).font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength:12)
                Text(Journal.duration(card.seconds)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }.padding(.vertical,14).padding(.trailing,12)
                .background(alignment:.leading) {
                    if selected { RoundedRectangle(cornerRadius:12).fill(tint.opacity(0.10)) }
                }.contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel("\(time), \(card.title), \(card.category), \(Journal.duration(card.seconds))").accessibilityAddTraits(selected ? .isSelected:[])
    }
}
struct DetailPanel:View {
    @ObservedObject var store:JournalStore
    let card:Activity?; let close:()->Void
    var body:some View {
        VStack(alignment:.leading,spacing:18) {
            HStack { Text("Activity").font(.headline); Spacer(); Button(action:close){Image(systemName:"xmark.circle.fill").foregroundStyle(.secondary)}.buttonStyle(.plain).help("Close inspector") }
            if let card {
                Circle().fill(store.tint(card.category)).frame(width:10,height:10)
                Text(card.category).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Text(card.title).font(.system(size:26,weight:.medium,design:.serif)).fixedSize(horizontal:false,vertical:true)
                Text(store.time(card.start)+" – "+store.time(card.end)+" · "+Journal.duration(card.seconds)).font(.subheadline).foregroundStyle(.secondary)
                Divider()
                Text("Observed on Mac").font(.subheadline.weight(.medium))
                ScrollView { Text(card.summary?.isEmpty == false ? card.summary! : "This activity has no additional summary.").font(.body).foregroundStyle(.secondary).frame(maxWidth:.infinity,alignment:.leading) }
                Label("Local Dayflow record",systemImage:"laptopcomputer").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Your day, in detail.").font(.system(size:24,design:.serif))
                Text("Select a moment to see its actual time, category, and available context.").font(.body).foregroundStyle(.secondary)
                Spacer()
            }
        }.padding(24).frame(maxHeight:.infinity,alignment:.topLeading)
    }
}
