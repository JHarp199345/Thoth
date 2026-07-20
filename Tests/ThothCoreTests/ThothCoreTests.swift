#if canImport(XCTest)
import XCTest
@testable import ThothCore

final class ThothCoreTests: XCTestCase {
    func testProposalStartsReadOnlyAndClampsConfidence() {
        let proposal = PlanEngine().proposeMove(
            source: URL(fileURLWithPath: "/tmp/source.txt"),
            destination: URL(fileURLWithPath: "/tmp/destination.txt"),
            reason: "Test proposal",
            confidence: 150
        )
        XCTAssertEqual(proposal.status, .proposed)
        XCTAssertEqual(proposal.confidence, 100)
    }
}
#endif
