import XCTest
@testable import IntentionalMacCore
final class JournalTests: XCTestCase {
    func testExcludeIdleAndDeduplication() {
        let records = Fixture.records()
        XCTAssertEqual(Journal.visible(records+records,hideIdle:true).count,5)
        XCTAssertEqual(Journal.visible(records,hideIdle:false).count,6)
    }
    func testUnionCountsOverlapOnce() {
        let date=Date(timeIntervalSince1970:0)
        let records=[Activity(record_id:1,category:"Study",title:"A",start:date,end:date.addingTimeInterval(120)),Activity(record_id:2,category:"Study",title:"B",start:date.addingTimeInterval(60),end:date.addingTimeInterval(180))]
        XCTAssertEqual(Journal.unionSeconds(records),180)
        XCTAssertEqual(Journal.totals(records).first?.seconds,180)
    }
    func testNarrativeAndFollowUpAreGrounded() {
        let cards=Fixture.records()
        XCTAssertTrue(Journal.narrative(cards).contains("engineering / product"))
        XCTAssertTrue(Journal.followUp("longest block",records:cards).contains("Designing the next prototype"))
        XCTAssertTrue(Journal.followUp("What about my future?",records:cards).contains("configured provider"))
        XCTAssertTrue(Journal.narrative([]).contains("no recorded"))
    }
    func testDecodeSourceTimestampAndRejectWrongDay() throws {
        let json = """
        {"schema_version":1,"date":"2026-12-22","time_zone":"America/New_York","cards":[{"record_id":1,"category":"Study","title":"Fixture","start":"2026-12-22T08:00:00-05:00","end":"2026-12-22T08:15:00-05:00"}]}
        """
        let d=Data(json.utf8); XCTAssertEqual(try DayflowSource.decodeSnapshot(d,day:"2026-12-22").cards.first?.seconds,900)
        XCTAssertThrowsError(try DayflowSource.decodeSnapshot(d,day:"2026-12-21"))
        XCTAssertNil(DayflowSource.date("2026-02-30",zone:"America/New_York"))
        XCTAssertEqual(DayflowSource.offset("2026-12-22",by:-1,zone:"America/New_York"),"2026-12-21")
    }
}
