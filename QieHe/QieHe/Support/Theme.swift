import SwiftUI

extension Color {
    /// 契合主色：深青色 / 墨绿
    static let qiehePrimary = Color(hex: "#1A6B5A")
    /// 风险等级：高风险红
    static let riskRed = Color(hex: "#D32F2F")
    /// 风险等级：需确认橙
    static let riskOrange = Color(hex: "#E67E22")
    /// 风险等级：低风险 / 已填绿
    static let riskGreen = Color(hex: "#2E7D32")
    /// 未填标记黄
    static let fieldUnfilled = Color(hex: "#F9A825")
    /// 已填标记绿
    static let fieldFilled = Color(hex: "#2E7D32")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
