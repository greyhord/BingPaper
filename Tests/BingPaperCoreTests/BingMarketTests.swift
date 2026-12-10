import Foundation
import Testing
import BingPaperCore

@Suite("BingMarket")
struct BingMarketTests {
    @Test("Given the code ja-JP, when BingMarket.market(code:) looks it up, then it returns the ja-JP entry of BingMarket.all")
    func looksUpKnownCode() {
        let market = BingMarket.market(code: "ja-JP")
        #expect(market.code == "ja-JP")
        #expect(BingMarket.all.contains(market))
        #expect(market.queryValue == "ja-JP")
    }

    @Test("Given a code BingPaper does not know, when BingMarket.market(code:) looks it up, then it returns the automatic market")
    func unknownCodeIsAutomatic() {
        #expect(BingMarket.market(code: "xx-XX") == .automatic)
    }

    @Test("Given BingMarket.all, when it is listed, then automatic comes first, codes are unique and only automatic has no query value")
    func listIsWellFormed() {
        #expect(BingMarket.all.first == .automatic)
        #expect(Set(BingMarket.all.map(\.code)).count == BingMarket.all.count)
        #expect(BingMarket.all.filter { $0.queryValue == nil } == [.automatic])
    }
}
