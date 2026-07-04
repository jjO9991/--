import Foundation

struct ContractField: Identifiable {
    let id: String
    let title: String
    var value: String
    var isFilled: Bool { !value.trimmingCharacters(in: .whitespaces).isEmpty }

    static let all: [ContractField] = [
        ContractField(id: "lessor", title: "出租方", value: ""),
        ContractField(id: "lessee", title: "承租方", value: ""),
        ContractField(id: "address", title: "地址", value: ""),
        ContractField(id: "term", title: "租期", value: ""),
        ContractField(id: "rent", title: "租金", value: ""),
        ContractField(id: "deposit", title: "押金", value: ""),
        ContractField(id: "paymentCycle", title: "付款周期", value: ""),
        ContractField(id: "maintenance", title: "维修责任", value: ""),
        ContractField(id: "earlyTermination", title: "提前解约", value: ""),
        ContractField(id: "breach", title: "违约责任", value: ""),
        ContractField(id: "others", title: "其他约定", value: "")
    ]
}

struct DraftMessage: Identifiable {
    let id = UUID()
    let isFromUser: Bool
    let text: String
}
