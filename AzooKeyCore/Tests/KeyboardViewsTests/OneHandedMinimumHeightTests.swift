import Foundation
@testable import KeyboardViews
import XCTest

/// TypeAI: 高さの下限は 100% の高さの 65%（以前は幅由来の高さの半分。2026-12-03 ユーザー指示「縦幅の最小サイズもう少し上げよう」）
final class OneHandedMinimumHeightTests: XCTestCase {
    func test_minimumHeightIsSixtyFivePercentOfFullHeight() {
        XCTAssertEqual(OneHandedVerticalResizeResult.minimumHeight(fullHeight: 200), 130, accuracy: 0.0001)
    }

    func test_dragBelowMinimumIsRejected() {
        let minimum = OneHandedVerticalResizeResult.minimumHeight(fullHeight: 200)
        XCTAssertNil(OneHandedVerticalResizeResult.movingTopHandle(
            initialHeight: 200, bottomOffset: 0, translation: 80, minimumHeight: minimum, maximumHeight: 200))
        XCTAssertEqual(OneHandedVerticalResizeResult.movingTopHandle(
            initialHeight: 200, bottomOffset: 0, translation: 70, minimumHeight: minimum, maximumHeight: 200)?.height, 130)
    }

    /// 以前の下限（半分）で低く保存した人も、上へ広げられる。いまより低くはできない
    func test_frameBelowMinimumCanStillGrow() {
        let minimum = OneHandedVerticalResizeResult.minimumHeight(fullHeight: 200)
        XCTAssertEqual(OneHandedVerticalResizeResult.movingTopHandle(
            initialHeight: 100, bottomOffset: 0, translation: -10, minimumHeight: minimum, maximumHeight: 200)?.height, 110)
        XCTAssertNil(OneHandedVerticalResizeResult.movingTopHandle(
            initialHeight: 100, bottomOffset: 0, translation: 10, minimumHeight: minimum, maximumHeight: 200))
    }
}
