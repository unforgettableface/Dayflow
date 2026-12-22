import SwiftUI
import IntentionalMacCore

struct ReflectView:View {
    @ObservedObject var store:JournalStore
    @State private var week=false
    @State private var question=""
    @State private var answer=""
    var records:[Activity] { week ? store.weekCards:store.cards }
    var totals:[CategoryTotal] { Journal.totals(records) }
    var body:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:26) {
                HStack {
                    VStack(alignment:.leading,spacing:5) { Text("Reflect").font(.system(size:36,weight:.medium,design:.serif)); Text(week ? "Seven days ending "+store.dateLabel:store.dateLabel).font(.subheadline).foregroundStyle(.secondary) }
                    Spacer()
                    Picker("Period",selection:$week){Text("Day").tag(false);Text("Week").tag(true)}.pickerStyle(.segmented).labelsHidden().frame(width:150)
                }
                if week && store.weekLoading { ProgressView("Reading the week…") }
                else if let error=week ? store.weekError:store.error { Label(error,systemImage:"exclamationmark.triangle").foregroundStyle(.orange) }
                else {
                    VStack(alignment:.leading,spacing:13) {
                        Text(week ? "A week in your life":"A day in your life").font(.title3.weight(.medium)).foregroundStyle(.secondary)
                        Text(Journal.narrative(records,week:week)).font(.system(size:28,weight:.regular,design:.serif)).lineSpacing(7).fixedSize(horizontal:false,vertical:true)
                        Text("Based on recorded Mac activity").font(.caption).foregroundStyle(.secondary)
                    }.padding(26).frame(maxWidth:.infinity,alignment:.leading)
                    .background {
                        RoundedRectangle(cornerRadius:20).fill(.thinMaterial)
                            .overlay(alignment:.topTrailing) { Circle().fill(Color.indigo.opacity(0.15)).frame(width:180,height:180).blur(radius:55).allowsHitTesting(false) }
                            .clipShape(RoundedRectangle(cornerRadius:20))
                    }
                    VStack(alignment:.leading,spacing:14) {
                        Text("Where your time went").font(.system(size:23,weight:.medium,design:.serif))
                        Text(Journal.duration(Journal.unionSeconds(Journal.visible(records,hideIdle:true)))+" recorded").font(.subheadline).foregroundStyle(.secondary)
                        ForEach(totals) { item in
                            HStack(spacing:12) {
                                Circle().fill(store.tint(item.category)).frame(width:8,height:8)
                                Text(item.category).font(.subheadline).frame(width:160,alignment:.leading)
                                GeometryReader { g in
                                    ZStack(alignment:.leading) {
                                        Capsule().fill(Color.primary.opacity(0.05))
                                        Capsule().fill(store.tint(item.category).opacity(0.68)).frame(width:g.size.width * min(1,item.seconds/max(1,totals.first?.seconds ?? 1)))
                                    }
                                }.frame(height:8)
                                Text(Journal.duration(item.seconds)).font(.caption.monospacedDigit()).frame(width:65,alignment:.trailing)
                            }
                        }
                    }.padding(24).background(.thinMaterial,in:RoundedRectangle(cornerRadius:18))
                    VStack(alignment:.leading,spacing:12) {
                        Text("Explore this reflection").font(.system(size:23,design:.serif))
                        HStack { suggestion("What did I do?"); suggestion("Longest recorded block"); suggestion("Time by category") }
                        HStack {
                            TextField("Ask a follow-up…",text:$question).textFieldStyle(.roundedBorder).onSubmit(submit)
                            Button(action:submit){Image(systemName:"arrow.up.circle.fill").font(.title2)}.buttonStyle(.borderless).disabled(question.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                        }
                        if !answer.isEmpty { Text(answer).font(.body).lineSpacing(5).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading).padding(12).background(.thinMaterial,in:RoundedRectangle(cornerRadius:12)) }
                        Text("Local answers from your recorded activity. Model-assisted questions will be added with your selected provider.").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }.padding(34).frame(maxWidth:900).frame(maxWidth:.infinity,alignment:.center)
        }.onChange(of:week){_,newValue in answer=""; if newValue { Task{await store.loadWeek()} } }
    }
    private func suggestion(_ label:String)->some View { Button(label){question=label; submit()}.buttonStyle(.bordered).controlSize(.small) }
    private func submit(){ guard !question.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else{return}; answer=Journal.followUp(question,records:records);question="" }
}
