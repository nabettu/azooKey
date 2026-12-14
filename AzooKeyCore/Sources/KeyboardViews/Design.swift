//
//  Design.swift
//  Keyboard
//
//  Created by ensan on 2020/12/25.
//  Copyright © 2020 ensan. All rights reserved.
//

import CustardKit
import Foundation
import KeyboardThemes
import SwiftUI
import SwiftUIUtils

/// タブに依存するデザイン上の数値を計算する構造体
public struct TabDependentDesign {
    let horizontalKeyCount: CGFloat
    let verticalKeyCount: CGFloat
    let orientation: KeyboardOrientation
    let layoutContext: KeyboardLayoutContext

    private var interfaceWidth: CGFloat
    private var interfaceHeight: CGFloat

    /// Keep the total key and spacing ratios at the standard QWERTY layout once
    /// the layout has more than ten horizontal keys.
    private var horizontalKeyCountForSizing: CGFloat {
        min(horizontalKeyCount, 10)
    }

    public init(
        width: Int,
        height: Int,
        interfaceSize: CGSize,
        layoutContext: KeyboardLayoutContext
    ) {
        self.horizontalKeyCount = CGFloat(width)
        self.verticalKeyCount = CGFloat(height)
        self.orientation = layoutContext.orientation
        self.layoutContext = layoutContext
        self.interfaceWidth = interfaceSize.width
        self.interfaceHeight = interfaceSize.height
    }

    public init(
        width: CGFloat,
        height: CGFloat,
        interfaceSize: CGSize,
        layoutContext: KeyboardLayoutContext
    ) {
        self.horizontalKeyCount = width
        self.verticalKeyCount = height
        self.orientation = layoutContext.orientation
        self.layoutContext = layoutContext
        self.interfaceWidth = interfaceSize.width
        self.interfaceHeight = interfaceSize.height
    }

    /// screenWidthとhorizontalKeyCountに依存
    var keyViewWidth: CGFloat {
        let horizontalKeyCountForSizing = self.horizontalKeyCountForSizing
        let coefficient: CGFloat
        switch orientation {
        case .vertical:
            coefficient = 5 / (5.1 + horizontalKeyCountForSizing / 10)
        case .horizontal:
            coefficient = 10 / (10.2 + horizontalKeyCountForSizing * 0.28)
        }
        return interfaceWidth / horizontalKeyCount * coefficient
    }

    /// This property calculate suitable height for normal keyView.
    @MainActor var keyViewHeight: CGFloat {
        let keyHeight = (keysHeight - (verticalKeyCount - 1) * verticalSpacing) / verticalKeyCount
        return keyHeight
    }

    var keysWidth: CGFloat {
        keyViewWidth * horizontalKeyCount + horizontalSpacing * (horizontalKeyCount - 1)
    }

    // resultViewの幅を全体から引いたもの。キーを配置して良い部分の高さ。
    @MainActor var keysHeight: CGFloat {
        interfaceHeight - (Design.keyboardBarHeight(interfaceHeight: interfaceHeight, context: layoutContext) + 12)
    }

    /// This property is equivarent to `CGSize(width: keyViewWidth, height: keyViewHeight)`. if you want to use only either of two, call `keyViewWidth` or `keyViewHeight` directly.
    @MainActor var keyViewSize: CGSize {
        CGSize(width: keyViewWidth, height: keyViewHeight)
    }

    var verticalSpacing: CGFloat {
        let spacing = switch orientation {
        case .vertical:
            interfaceWidth / 50
        case .horizontal:
            interfaceWidth / 107
        }
        guard verticalKeyCount > 4 else {
            return spacing
        }
        return spacing * 3 / (verticalKeyCount - 1)
    }

    /// screenWidthとhorizontalKeyCountとkeyViewWidthに依存
    var horizontalSpacing: CGFloat {
        if horizontalKeyCount <= 1 {
            return 0
        }
        let horizontalKeyCountForSizing = self.horizontalKeyCountForSizing
        let coefficient: CGFloat
        switch orientation {
        case .vertical:
            coefficient = (5 + horizontalKeyCountForSizing) / (7.5 + horizontalKeyCountForSizing)
        case .horizontal:
            coefficient = (8 + horizontalKeyCountForSizing) / (10 + horizontalKeyCountForSizing * 1.3)
        }
        if Design.fillsKeyboardWidth {
            // TypeAI: 端の余白を「キー間の半分」にして、キーを幅いっぱいに並べる。
            // 横向きの式は端に幅の 2.5% ずつ（iPhone Duo の内側で 20pt）残し、横に広い画面で隙間に見えた
            return (interfaceWidth - keyViewWidth * horizontalKeyCount) / horizontalKeyCount
        }
        return (interfaceWidth - keyViewWidth * horizontalKeyCount) / (horizontalKeyCount - 1) * coefficient
    }

    func keyViewWidth(widthCount: CGFloat) -> CGFloat {
        keyViewWidth * widthCount + horizontalSpacing * (widthCount - 1)
    }

    @MainActor func keyViewHeight(heightCount: CGFloat) -> CGFloat {
        keyViewHeight * heightCount + verticalSpacing * (heightCount - 1)
    }
}

/// タブに依存せず、キーボード全体で共通するデザイン上の数値を切り出した構造体。
public enum Design {
    public static let colors = Colors.default
    public static let fonts = Fonts.default
    public static let language = Language.default

    /// レイアウトのモード
    private enum LayoutMode {
        case phoneVertical
        case phoneHorizontal
        case padVertical
        case padHorizontal
    }

    /// レイアウトモードを決定する
    /// 特に、iPadでフローティングキーボードを利用する場合は`phoneVertical`になる。
    private static func layoutMode(context: KeyboardLayoutContext) -> LayoutMode {
        if context.idiom == .pad, context.containerWidth < 400 {
            return .phoneVertical
        }
        switch (context.orientation, context.idiom) {
        case (.vertical, .phone):
            return .phoneVertical
        case (.vertical, .pad):
            return .padVertical
        case (.horizontal, .phone):
            return .phoneHorizontal
        case (.horizontal, .pad):
            return .padHorizontal
        }
    }
    /// キーボードの下に空ける余白。
    ///
    /// iOS は `needsInputModeSwitchKey == false` のとき（システムが地球儀と
    /// マイクを自前で描くとき）、キーボードビューの下に領域を確保して
    /// `safeAreaInsets.bottom` で知らせてくる。ここを 0 のままにすると
    /// キーの最下段がその領域に潜り、地球儀・マイクと重なる。
    /// ホスト側から `view.safeAreaInsets.bottom` を入れること。
    /// keyboardScreenHeight(context:) がメインアクター外でも呼ばれるので nonisolated(unsafe)
    nonisolated(unsafe) public static var keyboardScreenBottomPadding: CGFloat = 0

    /// TypeAI: キーを幅いっぱいに並べる（端の余白をキー間の半分にする）。
    /// iPhone Duo のような横に広い画面でだけホストが立てる
    nonisolated(unsafe) public static var fillsKeyboardWidth: Bool = false

    /// TypeAI: 片手モードで、枠の右端に空けておく幅。iPhone Duo の内側では右の縁とカメラの上のタッチが届かず、
    /// 右端まで寄せると右の列のキーが押せない。ホストが画面に応じて決める。0 なら右端まで寄せる
    nonisolated(unsafe) public static var oneHandedTrailingReservedWidth: CGFloat = 0

    /// TypeAI: 候補バーの高さの下限。バーは中身の高さに比例するので、高さを固定して
    /// 詰めた画面（iPhone Duo の内側で 39pt）では AI ボタンや候補が窮屈になる。0 なら下限なし
    nonisolated(unsafe) public static var minimumKeyboardBarHeight: CGFloat = 0

    /// TypeAI: 全幅に戻すとき（タブ切替・回転）の中身の高さ。nil なら azooKey の値（保存値・幅由来）。
    /// ホストが高さを固定する画面（iPhone Duo）で、幅由来の高さを一瞬描いてから書き戻されるちらつきを防ぐ
    nonisolated(unsafe) public static var fixedFullWidthInterfaceHeight: CGFloat? = nil

    /// TypeAI: 絵文字キー（`changeKeyboard` の絵文字）の行き先をホストが決める。引数はキーの格子の列（x）。
    /// nil を返すか未設定なら絵文字タブ。両手フリックで、押した側の半分だけ絵文字の一覧にするのに使う
    /// 読み書きともメインスレッドに限る（キーを押したときに読むので、登録・解除と競合させない。ai-review の指摘）
    @MainActor public static var emojiKeyTab: (@MainActor (_ gridX: CGFloat) -> TabData?)? = nil

    /// TypeAI: 埋め込みの絵文字の一覧（`EmojiTab(embeddedSize:)`）に出す「戻る」キーの行き先。nil なら出さない。
    /// 両手フリックで押した側だけ絵文字にしているときに、両手へ戻すのに使う（反対側の絵文字キーだけでは見つけにくい）
    @MainActor public static var embeddedEmojiBackTab: (@MainActor () -> TabData?)? = nil

    /// TypeAI: 絵文字キーを押したときに移るタブ（`emojiKeyTab`）。押した時点の状態で決める
    @MainActor static func emojiKeyTabData(gridX: CGFloat?) -> TabData {
        if let gridX, let tab = emojiKeyTab?(gridX) {
            return tab
        }
        return .system(.emoji_tab)
    }

    /// TypeAI: 絵文字タブの行数。nil なら azooKey の既定（縦 5 行・横 3 行）。
    /// iPhone Duo の内側は横向き扱いだが縦に十分な高さがあり、3 行では絵文字が大きすぎた
    nonisolated(unsafe) public static var emojiTabVerticalCount: Int? = nil

    /// TypeAI: custard の格子のうち、絵文字の一覧を埋め込む列（custard の identifier ごと）。
    /// フリック配列を片側に寄せ、空けた側に絵文字タブの中身を出す（iPhone Duo の内側・iPad）
    public struct EmbeddedEmojiPanel: Sendable, Equatable {
        public var column: Int
        public var width: Int
        public init(column: Int, width: Int) {
            self.column = column
            self.width = width
        }
    }
    nonisolated(unsafe) public static var embeddedEmojiPanels: [String: EmbeddedEmojiPanel] = [:]

    /// This property calculate suitable width for normal keyView.
    public static func keyboardScreenHeight(
        context: KeyboardLayoutContext,
        upsideComponent: UpsideComponent?
    ) -> CGFloat {
        keyboardHeight(context: context, upsideComponent: upsideComponent) + keyboardScreenBottomPadding
    }

    /// resultViewのpadding高さ（hideResultBar時は0にして余白を削減）
    /// keyboardHeight(context:) がメインアクター外でも呼ばれるので nonisolated(unsafe)。書き換えるのはホストの起動時だけ
    nonisolated(unsafe) public static var resultViewPaddingHeight: CGFloat = 12

    /// screenWidthに依存して決定する
    public static func keyboardHeight(
        context: KeyboardLayoutContext,
        upsideComponent: UpsideComponent? = nil
    ) -> CGFloat {
        let scale: CGFloat
        if let upsideComponent {
            switch context.orientation {
            case .vertical:
                scale = min(2.2, 1.0 + upsideComponentScale(upsideComponent).vertical)
            case .horizontal:
                scale = min(2.2, 1.0 + upsideComponentScale(upsideComponent).horizontal)
            }
        } else {
            scale = 1
        }
        let width = max(0, context.containerWidth)
        switch layoutMode(context: context) {
        case .phoneVertical:
            return 51 / 74 * width * scale + resultViewPaddingHeight
        case .padVertical:
            return 15 / 31 * width * scale + resultViewPaddingHeight
        case .phoneHorizontal:
            return 17 / 56 * width * scale + resultViewPaddingHeight
        case .padHorizontal:
            return 5 / 18 * width * scale + resultViewPaddingHeight
        }
    }

    private static func upsideComponentScale(_ component: UpsideComponent) -> (vertical: CGFloat, horizontal: CGFloat) {
        switch component {
        case .search:
            return (vertical: 0.5, horizontal: 0.5)
        case .supplementaryCandidates:
            return (vertical: 0.15, horizontal: 0.15)
        case .reportSuggestion:
            return (vertical: 0.2, horizontal: 0.2)
        }
    }

    public static func upsideComponentHeight(
        _ component: UpsideComponent,
        context: KeyboardLayoutContext
    ) -> CGFloat {
        Design.keyboardHeight(context: context, upsideComponent: component)
            - Design.keyboardHeight(context: context, upsideComponent: nil)
    }
    /// バー部分の高さは`interfaceHeight`に基づいて決定する
    static func keyboardBarHeight(
        interfaceHeight: CGFloat,
        context: KeyboardLayoutContext
    ) -> CGFloat {
        max(minimumKeyboardBarHeight, proportionalKeyboardBarHeight(interfaceHeight: interfaceHeight, context: context))
    }

    private static func proportionalKeyboardBarHeight(
        interfaceHeight: CGFloat,
        context: KeyboardLayoutContext
    ) -> CGFloat {
        switch layoutMode(context: context) {
        case .phoneVertical:
            return (interfaceHeight - 12) * 37 / 204
        // return screenWidth / 8
        case .padVertical:
            return (interfaceHeight - 12) * 31 / 180
        // return screenWidth / 12
        case .phoneHorizontal:
            return (interfaceHeight - 12) * 28 / 153
        // return screenWidth / 18
        case .padHorizontal:
            return (interfaceHeight - 12) * 9 / 55
        // return screenWidth / 22
        }
    }

    @MainActor static func largeTextViewFontSize(
        _ text: String,
        upsideComponent: UpsideComponent?,
        context: KeyboardLayoutContext
    ) -> CGFloat {
        let font = UIFont.systemFont(ofSize: 10)
        let size = text.size(withAttributes: [.font: font])
        // 閉じるボタンの高さの分
        return (self.keyboardScreenHeight(context: context, upsideComponent: upsideComponent) * 0.85) / size.height * 10
    }

    public enum Fonts: Sendable {
        case `default`
        func azooKeyIconFont(fixedSize: CGFloat) -> Font {
            Font.custom("AzooKeyIcon-Regular", fixedSize: fixedSize)
        }

        public func azooKeyIconFont(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
            Font.custom("AzooKeyIcon-Regular", size: size, relativeTo: style)
        }

        @MainActor public func iconFontSize(keyViewFontSizePreference: CGFloat) -> CGFloat {
            if keyViewFontSizePreference != -1 {
                return UIFontMetrics.default.scaledValue(for: keyViewFontSizePreference)
            }
            return UIFontMetrics.default.scaledValue(for: 20)
        }

        @MainActor func iconImageFont(keyViewFontSizePreference: CGFloat, theme: ThemeData<some ApplicationSpecificTheme>) -> Font {
            Font.system(size: self.iconFontSize(keyViewFontSizePreference: keyViewFontSizePreference), weight: theme.textFont.weight)
        }

        func resultViewFontSize(userPrefrerence: CGFloat) -> CGFloat {
            userPrefrerence == -1 ? 18 : userPrefrerence
        }

        func resultViewFont(theme: ThemeData<some ApplicationSpecificTheme>, userSizePrefrerence: CGFloat, fontSize: CGFloat? = nil) -> Font {
            Font.system(size: fontSize ?? resultViewFontSize(userPrefrerence: userSizePrefrerence)).weight(theme.textFont.weight)
        }

        func forceJapaneseFont(text: String) -> AttributedString {
            var attributedString = AttributedString(text)
            attributedString.languageIdentifier = "ja"
            return attributedString
        }

        func forceJapaneseFont(text: String, theme: ThemeData<some ApplicationSpecificTheme>, userSizePrefrerence: CGFloat) -> AttributedString {
            let baseFont = self.resultViewFont(theme: theme, userSizePrefrerence: userSizePrefrerence)

            var attributedString = AttributedString(text)
            attributedString.languageIdentifier = "ja"
            attributedString.font = baseFont

            return attributedString
        }

        enum LabelFontSizeStrategy {
            case max
            case xlarge
            case large
            case medium
            case small
            case xsmall
            case xxsmall

            var scale: CGFloat {
                switch self {
                case .xlarge:
                    return 1.2
                case .large, .max:
                    return 1
                case .medium:
                    return 0.8
                case .small:
                    return 0.7
                case .xsmall:
                    return 0.6
                case .xxsmall:
                    return 0.5
                }
            }
        }

        private func getMaximumFontSize(for text: String, width: CGFloat, maxFontSize: Int) -> CGFloat {
            var lowerBound = 9
            var upperBound = maxFontSize
            var mid = 0
            while lowerBound < upperBound {
                mid = (lowerBound + upperBound + 1) / 2
                let size = UIFontMetrics.default.scaledValue(for: CGFloat(mid))
                let font = UIFont.systemFont(ofSize: size, weight: .regular)
                let title_size = text.size(withAttributes: [.font: font])
                if title_size.width < width * 0.95 {
                    lowerBound = mid
                } else {
                    upperBound = mid - 1
                }
            }
            let size = UIFontMetrics.default.scaledValue(for: CGFloat(lowerBound))
            return size
        }

        @MainActor func keyLabelFont(text: String, width: CGFloat, fontSize: LabelFontSizeStrategy, userDecidedSize: CGFloat, theme: ThemeData<some ApplicationSpecificTheme>) -> Font {
            if case .max = fontSize {
                let size = self.getMaximumFontSize(for: text, width: width, maxFontSize: 100)
                return Font.system(size: size, weight: theme.textFont.weight, design: .default)
            }

            if userDecidedSize != -1 {
                return .system(size: userDecidedSize * fontSize.scale, weight: theme.textFont.weight, design: .default)
            }
            let maxFontSize = if text.count == 1 {
                Int(25 * fontSize.scale)
            } else {
                Int(22 * fontSize.scale)
            }
            let size = self.getMaximumFontSize(for: text, width: width, maxFontSize: maxFontSize)
            return Font.system(size: size, weight: theme.textFont.weight, design: .default)
        }
    }

    public enum Colors: Sendable {
        case `default`

        public var backGroundColor: Color {
            Color("BackGroundColor_iOS15")
        }

        public var nativeSpecialKeyColor: Color {
            Color("NativeSpecialKeyColor")
        }

        public var specialEnterKeyColor: Color {
            Color("OpenKeyColor")
        }

        public var normalKeyColor: Color {
            Color("NormalKeyColor")
        }

        public var specialKeyColor: Color {
            Color("TabKeyColor_iOS15")
        }

        public var highlightedKeyColor: Color {
            Color("HighlightedKeyColor")
        }

        public var suggestKeyColor: Color {
            .white
        }
    }

    public enum Language: Sendable {
        case `default`

        func getEnterKeyText(_ state: EnterKeyState) -> String {
            switch state {
            case .complete:
                return "確定"  // 変換確定時はテキスト表示
            case let .return(type):
                switch type {
                case .default:
                    return "return"
                case .go:
                    return "開く"
                case .google:
                    return "ググる"
                case .join:
                    return "参加"
                case .next:
                    return "次へ"
                case .route:
                    return "経路"
                case .search:
                    return "検索"
                case .send:
                    return "送信"
                case .yahoo:
                    return "Yahoo!"
                case .done:
                    return "完了"
                case .emergencyCall:
                    return "緊急連絡"
                case .continue:
                    return "続行"
                @unknown default:
                    return "改行"
                }
            }
        }
    }
}
