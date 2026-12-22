import Foundation
public enum Fixture {
    public static let day = "2026-12-22"
    public static func records() -> [Activity] {
        let start = ISO8601DateFormatter().date(from:"2026-12-22T13:00:00Z")!
        func a(_ id:Int,_ cat:String,_ title:String,_ offset:Double,_ len:Double,_ detail:String) -> Activity {
            Activity(record_id:id,category:cat,title:title,summary:detail,start:start.addingTimeInterval(offset*60),end:start.addingTimeInterval((offset+len)*60))
        }
        return [
            a(1,"Personal","Coffee and a quiet start",0,20,"A few minutes organizing the day."),
            a(2,"Research & Strategy","Exploring ideas for a new project",25,45,"Reviewed two approaches and saved questions."),
            a(3,"Engineering / Product","Designing the next prototype",75,65,"Sketched the user flow and built a small interface."),
            a(4,"Communication","Caught up with a friend",145,20,"Read and responded to messages."),
            a(5,"Idle","Away from the Mac",165,30,"No activity recorded."),
            a(6,"Study","Read and took notes",200,35,"Reviewed a chapter and made notes.")
        ]
    }
}
