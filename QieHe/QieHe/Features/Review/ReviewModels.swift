import Foundation
import SwiftUI

enum Stance: String, CaseIterable {
    case lessee = "我是承租方"
    case lessor = "我是出租方"
    case neutral = "中立看看"

    var icon: String {
        switch self {
        case .lessee: return "person"
        case .lessor: return "building.2"
        case .neutral: return "eyes"
        }
    }
}

enum RiskLevel: String {
    case high = "高风险"
    case medium = "需确认"
    case low = "低风险"

    var color: Color {
        switch self {
        case .high: return .riskRed
        case .medium: return .riskOrange
        case .low: return .riskGreen
        }
    }
}

struct RiskCardData: Identifiable {
    let id = UUID()
    let level: RiskLevel
    let title: String
    let quote: String
    let plainLanguage: String
    let suggestion: String
}

struct ProcessingStep: Identifiable {
    let id = UUID()
    let text: String
    var isDone: Bool
}

enum ReviewStage: Equatable {
    case upload
    case processing
    case result
}

enum InputMode {
    case photo
    case file
    case paste
}

let mockRisks: [RiskCardData] = [
    RiskCardData(
        level: .high,
        title: "缺少房屋交接清单",
        quote: "甲方将房屋交付乙方使用，房屋内设施、设备应符合正常使用条件。",
        plainLanguage: "合同没有写清楚交房时屋里有哪些东西、坏不坏，退房时容易扯皮。",
        suggestion: "建议增加附件《房屋交接清单》，列明家具家电品牌型号及现状."
    ),
    RiskCardData(
        level: .high,
        title: "违约金比例过高",
        quote: "任何一方提前终止合同，需向对方支付剩余租期总租金20%的违约金。",
        plainLanguage: "提前退租要赔全部剩余租金的20%，金额可能远超合理范围。",
        suggestion: "建议将违约金上限改为一个月租金，或与实际损失挂钩."
    ),
    RiskCardData(
        level: .medium,
        title: "维修责任笔糊",
        quote: "租赁期间，房屋及设施的维修由责任方承担。",
        plainLanguage: "没有说清楚自然损坏谁来修，口头约定容易变卦。",
        suggestion: "建议明确：非乙方人为损坏由甲方承担，24小时内到场维修."
    ),
    RiskCardData(
        level: .low,
        title: "未约定转租权",
        quote: "乙方不得擅自转租房屋。",
        plainLanguage: "若工作变动想转租，需要补写补充条款。",
        suggestion: "可经甲方书面同意后部分转租，建议补充."
    )
]
