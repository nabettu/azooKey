@testable import KeyboardViews
import XCTest

/// TypeAI: 絵文字タブの行数。iPhone Duo の内側（横向き扱い）は 3 行だと絵文字が大きすぎたので、ホストが 5 行にできる
final class EmojiTabVerticalCountTests: XCTestCase {
    func test_defaultsFollowOrientation() {
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil), 5)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .horizontal, override: nil), 3)
    }

    func test_hostOverrideWinsInHorizontal() {
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .horizontal, override: 5), 5)
    }

    func test_embeddedIsAlwaysFive() {
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: true, orientation: .horizontal, override: 3), 5)
    }

    func test_invalidOverrideIsIgnored() {
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .horizontal, override: 0), 3)
    }

    /// サイズ調整で縮めたときは行数を減らす。行数 × √(高さの割合) を四捨五入する（ただし絵文字が 100% より大きくならない行数は残す）
    /// （2026-11-25 ユーザー指示「縮めたら絵文字も小さく」→ 中間案。2026-12-03「縮めたら行数も減らして」で、切り上げだと
    /// 64% まで 5 行のままだったので、80% を下回ったら 4 行に減るようにした）
    func test_shrunkKeyboardShowsFewerRows() {
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 1), 5)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 0.9), 5)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 0.8), 5)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 0.79), 4)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: true, orientation: .horizontal, override: nil, heightRatio: 0.75), 4)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 0.45), 3)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .horizontal, override: nil, heightRatio: 0.7), 3)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 0.6), 4)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 0.55), 4)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 0.5), 4)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .horizontal, override: nil, heightRatio: 0.6), 2)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: true, orientation: .horizontal, override: nil, heightRatio: 0.55), 4)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .horizontal, override: 5, heightRatio: 0.55), 4)
    }

    /// 最小（100% の半分）まで縮めても 2 行は残す。100% より高くしても行は増やさない
    func test_rowCountIsClampedBetweenTwoAndBase() {
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .horizontal, override: nil, heightRatio: 0.3), 2)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 0.1), 2)
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .vertical, override: nil, heightRatio: 1.4), 5)
        // ホストが 1 行を指定したら、縮めても 1 行のまま（2 行に増やさない）
        XCTAssertEqual(emojiTabVerticalCount(isEmbedded: false, orientation: .horizontal, override: 1, heightRatio: 0.5), 1)
    }

    func test_heightRatioOfShrunkInterface() {
        XCTAssertEqual(emojiTabHeightRatio(interfaceHeight: 200, fullHeight: 250), 0.8, accuracy: 0.0001)
        XCTAssertEqual(emojiTabHeightRatio(interfaceHeight: 300, fullHeight: 250), 1)
        XCTAssertEqual(emojiTabHeightRatio(interfaceHeight: 200, fullHeight: 0), 1)
    }

    /// 絵文字の大きさ（100% のときとの比）は、高さの割合と 1 未満のあいだに収まる（行間の分を見込んで、1 ちょうども避ける）。
    /// キーと同じだけ小さくはしない（窮屈になる）・100% より大きくもしない（四捨五入で 1.1 倍になった件。2026-11-25 ユーザー指摘）
    func test_emojiScaleStaysBetweenRatioAndFull() {
        for ratio in stride(from: CGFloat(0.4), to: 0.995, by: 0.01) {  // 1 ちょうど（縮めていない）は 100% そのもの
            for orientation in [KeyboardOrientation.vertical, .horizontal] {
                let base = emojiTabVerticalCount(isEmbedded: false, orientation: orientation, override: nil)
                let rows = emojiTabVerticalCount(isEmbedded: false, orientation: orientation, override: nil, heightRatio: ratio)
                let scale = ratio * CGFloat(base) / CGFloat(rows)
                XCTAssertLessThan(scale, 1 - 0.0001, "ratio=\(ratio) rows=\(rows)")
                XCTAssertGreaterThanOrEqual(scale, ratio - 0.0001, "ratio=\(ratio) rows=\(rows)")
            }
        }
    }

    /// 行間（5pt）を引いた実寸で、縮めたときの絵文字が 100% のときより大きくならない（ai-review の P2。
    /// 割合だけで比べると、3 → 2 行の境界のすぐ下で 63.3 → 64.2pt と大きくなった）
    func test_actualCellSizeNeverExceedsFullSizeWithRowSpacing() {
        let spacing: CGFloat = 5
        for fullRowsHeight in [CGFloat(150), 200, 260] {
            for ratio in stride(from: CGFloat(0.4), to: 0.9999, by: 0.0025) {
                for orientation in [KeyboardOrientation.vertical, .horizontal] {
                    let base = emojiTabVerticalCount(isEmbedded: false, orientation: orientation, override: nil)
                    let rows = emojiTabVerticalCount(
                        isEmbedded: false, orientation: orientation, override: nil, heightRatio: ratio,
                        fullRowsHeight: fullRowsHeight, rowSpacing: spacing)
                    let full = (fullRowsHeight - spacing * CGFloat(base - 1)) / CGFloat(base)
                    let cell = (fullRowsHeight * ratio - spacing * CGFloat(rows - 1)) / CGFloat(rows)
                    XCTAssertLessThanOrEqual(cell, full + 0.0001, "h=\(fullRowsHeight) ratio=\(ratio) rows=\(rows)")
                }
            }
        }
        XCTAssertEqual(emojiTabVerticalCount(
            isEmbedded: false, orientation: .horizontal, override: nil, heightRatio: 0.6666,
            fullRowsHeight: 200, rowSpacing: spacing), 3)
    }
}
