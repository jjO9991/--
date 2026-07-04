import Foundation

enum ChatMode: String, Identifiable {
    case draft, review
    var id: String { rawValue }

    var placeholder: String {
        switch self {
        case .draft: return "描述你的租赁需求…"
        case .review: return "粘贴或输入合同文本…"
        }
    }

    var label: String {
        switch self {
        case .draft: return "生成合同"
        case .review: return "审核合同"
        }
    }
    var icon: String {
        switch self {
        case .draft: return "doc.text"
        case .review: return "magnifyingglass"
        }
    }
}

struct ChatItem: Identifiable {
    let id = UUID()
    let isUser: Bool
    let kind: Kind

    enum Kind {
        case text(String)
        case fieldPanel                          // 字段完整度卡片（生成模式）
        case contractPreview                      // 合同预览
        case contractExport                       // 导出 PDF 按钮
        case stancePicker                        // 立场选择卡（审核模式）
        case startReview                          // 开始审查按钮
        case reviewStep(String)                  // 单步进度（如 "识别文字"）
        case riskSummary                         // 风险结论摘要
        case riskCard(RiskCardData)             // 单张风险卡
        case reviewExport                        // 导出审查报告
    }
}
