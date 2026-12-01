import CoreGraphics
@testable import KeyboardViews
import XCTest

final class ResizingHandleHitAreaTests: XCTestCase {
    private let size = CGSize(width: 390, height: 260)
    private let edgeRatio: CGFloat = 1 / 5

    private func rect(_ edge: ResizingHandleHitArea.Edge, size: CGSize? = nil) -> CGRect {
        ResizingHandleHitArea.rect(for: edge, in: size ?? self.size, edgeRatio: edgeRatio)
    }

    func test_hitAreaIsAtLeastMinimumThickness() {
        // 小さく縮めたキーボードでも、指で掴める厚みを保つ
        let small = CGSize(width: 120, height: 120)
        XCTAssertGreaterThanOrEqual(rect(.left, size: small).width, ResizingHandleHitArea.minimumThickness)
        XCTAssertGreaterThanOrEqual(rect(.right, size: small).width, ResizingHandleHitArea.minimumThickness)
        XCTAssertGreaterThanOrEqual(rect(.top, size: small).height, ResizingHandleHitArea.minimumThickness)
    }

    func test_hitAreaCoversDrawnLines() {
        // 描いている線の帯（端から 1/8・中央の ±edgeRatio*0.8）を含む
        let left = rect(.left)
        XCTAssertLessThanOrEqual(left.minX, 0)
        XCTAssertGreaterThanOrEqual(left.maxX, size.width / 8)
        XCTAssertLessThanOrEqual(left.minY, size.height / 2 - size.height * edgeRatio * 0.8)
        XCTAssertGreaterThanOrEqual(left.maxY, size.height / 2 + size.height * edgeRatio * 0.8)

        let top = rect(.top)
        XCTAssertLessThanOrEqual(top.minY, 0)
        XCTAssertGreaterThanOrEqual(top.maxY, size.height / 8)
        XCTAssertLessThanOrEqual(top.minX, size.width / 2 - size.width * edgeRatio * 0.8)
        XCTAssertGreaterThanOrEqual(top.maxX, size.width / 2 + size.width * edgeRatio * 0.8)
    }

    /// 上のつまみは線の下だけでなく、枠の上辺の外側と、幅いっぱいで掴める（2026-11-25 ユーザー指摘「触れる領域が狭すぎる」）
    func test_topHandleSpansFullWidthAndReachesAboveTheEdge() {
        let top = rect(.top)
        XCTAssertLessThanOrEqual(top.minX, 0)
        XCTAssertGreaterThanOrEqual(top.maxX, size.width)
        XCTAssertLessThanOrEqual(top.minY, -ResizingHandleHitArea.outset)
    }

    /// 左右のつまみも枠の外側から掴め、上のつまみの下から枠の下端まで届く
    func test_sideHandlesReachOutsideAndSpanBelowTopHandle() {
        let left = rect(.left)
        let right = rect(.right)
        let top = rect(.top)
        XCTAssertLessThanOrEqual(left.minX, -ResizingHandleHitArea.outset)
        XCTAssertGreaterThanOrEqual(right.maxX, size.width + ResizingHandleHitArea.outset)
        XCTAssertEqual(left.minY, top.maxY, accuracy: 0.001)
        XCTAssertEqual(left.maxY, size.height, accuracy: 0.001)
        XCTAssertEqual(right.width, left.width, accuracy: 0.001)
        XCTAssertEqual(right.minY, left.minY, accuracy: 0.001)
    }

    func test_sideAndTopHandlesDoNotOverlap() {
        // 角で左右のハンドルと上のハンドルが重なると、どちらのドラッグになるかが曖昧になる
        for small in [size, CGSize(width: 120, height: 120)] {
            for side in [ResizingHandleHitArea.Edge.left, .right] {
                XCTAssertFalse(rect(side, size: small).intersects(rect(.top, size: small)), "\(side) \(small)")
            }
        }
    }

    /// 小さく縮めた枠でも、左右の線の全体が左右のつまみに入る（上のつまみに取られない）
    func test_sideLinesBelongToSideHandlesOnSmallFrames() {
        for small in [CGSize(width: 120, height: 120), CGSize(width: 300, height: 100)] {
            let lineTop = small.height / 2 - small.height * edgeRatio * 0.8
            XCTAssertLessThanOrEqual(rect(.left, size: small).minY, lineTop, "\(small)")
            XCTAssertLessThanOrEqual(rect(.right, size: small).minY, lineTop, "\(small)")
        }
    }

    // MARK: 画面の右端の触れない帯（2026-11-30 Duo 実機で確認）

    /// Duo 実機では、キーボードの右端から約 35pt の帯を触っても拡張にタッチが届かない（左端は 16pt でも届く）。
    /// キーを右へ寄せると右のつまみがその帯に描かれて「触っても動かない」になった（2026-11-30 ユーザー指摘）
    func test_rightHandleMovesInwardWhenFrameTouchesRightEdge() {
        let containerWidth: CGFloat = 655
        let inset = ResizingHandleHitArea.rightInset(frameMaxX: containerWidth, containerWidth: containerWidth)
        XCTAssertEqual(inset, ResizingHandleHitArea.rightEdgeDeadZone, accuracy: 0.001)

        let size = CGSize(width: 398, height: 277)
        let frameMinX = containerWidth - size.width
        let right = ResizingHandleHitArea.rect(for: .right, in: size, edgeRatio: edgeRatio, rightInset: inset)
        // 帯の外（右端から rightEdgeDeadZone より内側）に、最小の厚み以上の掴める幅がある
        let reachableMaxX = containerWidth - ResizingHandleHitArea.rightEdgeDeadZone
        XCTAssertGreaterThanOrEqual(
            reachableMaxX - (frameMinX + right.minX), ResizingHandleHitArea.minimumThickness
        )
        // 描く線（右端から inset 内側 〜 さらに 1/8）が掴める範囲に入る
        XCTAssertLessThanOrEqual(right.minX, size.width - inset - size.width / 8)
        XCTAssertGreaterThanOrEqual(right.maxX, size.width - inset)
    }

    /// 右端から離れていれば、これまでどおり枠の右辺に置く
    func test_rightHandleStaysAtEdgeWhenFrameIsAwayFromRightEdge() {
        XCTAssertEqual(ResizingHandleHitArea.rightInset(frameMaxX: 473, containerWidth: 655), 0)
        // 変更前の計算（右辺から thickness 内側 〜 outset 外側）と同じ
        let thickness = max(size.width / 8 + ResizingHandleHitArea.padding, ResizingHandleHitArea.minimumThickness)
        let right = ResizingHandleHitArea.rect(for: .right, in: size, edgeRatio: edgeRatio, rightInset: 0)
        XCTAssertEqual(right.minX, size.width - thickness, accuracy: 0.001)
        XCTAssertEqual(right.maxX, size.width + ResizingHandleHitArea.outset, accuracy: 0.001)
        // 帯に一部だけかかるときは、かかった分だけ内側へずらす
        XCTAssertEqual(
            ResizingHandleHitArea.rightInset(frameMaxX: 655 - 10, containerWidth: 655),
            ResizingHandleHitArea.rightEdgeDeadZone - 10,
            accuracy: 0.001
        )
    }

    /// 小さく縮めて右に寄せても、内側へずらした右のつまみが左のつまみと重ならない
    func test_insetRightHandleDoesNotOverlapLeftHandleOnSmallFrames() {
        let inset = ResizingHandleHitArea.rightEdgeDeadZone
        for small in [CGSize(width: 120, height: 120), CGSize(width: 160, height: 200)] {
            let left = ResizingHandleHitArea.rect(for: .left, in: small, edgeRatio: edgeRatio)
            let right = ResizingHandleHitArea.rect(for: .right, in: small, edgeRatio: edgeRatio, rightInset: inset)
            XCTAssertGreaterThanOrEqual(right.minX, left.maxX, "\(small)")
            XCTAssertLessThanOrEqual(right.minX, small.width - inset, "\(small)")
        }
    }

    /// 小さく縮めた枠では、右のつまみの線を中央の操作ボタンに重ねない（重なると ✓ が押されてサイズ調整が終わる。ai-review の指摘）
    func test_rightInsetIsCappedSoLineDoesNotOverlapControlButtons() {
        let containerWidth: CGFloat = 655
        for small in [CGSize(width: 120, height: 236), CGSize(width: 200, height: 260), CGSize(width: 398, height: 277)] {
            let half = ResizingHandleHitArea.controlButtonsHalfWidth(size: small, initialSize: CGSize(width: 655, height: 277))
            let inset = ResizingHandleHitArea.rightInset(
                frameMaxX: containerWidth,
                containerWidth: containerWidth,
                maximumInset: small.width / 2 - half
            )
            XCTAssertGreaterThanOrEqual(small.width - inset, small.width / 2 + half - 0.001, "\(small)")
        }
        // 広い枠では上限にかからず、帯の分だけずらす
        XCTAssertEqual(
            ResizingHandleHitArea.rightInset(frameMaxX: containerWidth, containerWidth: containerWidth, maximumInset: 100),
            ResizingHandleHitArea.rightEdgeDeadZone
        )
    }
}
