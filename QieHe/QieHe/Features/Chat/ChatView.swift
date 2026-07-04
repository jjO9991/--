import SwiftUI

struct ChatView: View {
    // 通用
    @State private var mode: ChatMode?
    @State private var items: [ChatItem] = []
    @State private var input = ""

    // mode pill 动画
    @Namespace private var pillNS

    // 生成合同 — 多轮追问流
    @State private var fields = ContractField.all
    @State private var pendingFieldIndex: Int? = nil   // 当前待填写的字段
    @State private var showFieldEditor = false
    @State private var fieldEditorText = ""

    // 审核合同 — 线性确认流
    @State private var reviewContractText: String? = nil
    @State private var reviewStance: Stance? = nil
    @State private var reviewStarted = false

    // 附件 sheet
    @State private var showAttachSheet = false
    @State private var showPasteTextSheet = false
    @State private var showCameraAlert = false
    @State private var showFileAlert = false
    @State private var pasteBuffer = ""

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            scrollArea
            inputBar
            disclaimer
        }
        .background(Color(.systemBackground))
        .onAppear { seedWelcome() }
        .sheet(isPresented: $showPasteTextSheet) {
            pasteTextSheet
        }
        .alert("功能开发中", isPresented: $showCameraAlert) {
            Button("好的", role: .cancel) {}
        }
        .alert("功能开发中", isPresented: $showFileAlert) {
            Button("好的", role: .cancel) {}
        }
        .alert(editingFieldTitle, isPresented: $showFieldEditor) {
            TextField("输入内容", text: $fieldEditorText)
                .autocorrectionDisabled()
            Button("取消", role: .cancel) {}
            Button("确认") { commitFieldEditing() }
        }
    }

    // MARK: - Welcome

    private func seedWelcome() {
        guard items.isEmpty else { return }
        items.append(ai("请先选择模式～"))
    }

    // MARK: - Mode pill

    private var inputPlaceholder: String {
        switch mode {
        case .none: return "请先选择模式"
        case .draft, .review: return mode!.placeholder
        }
    }

    private var modePill: some View {
        HStack(spacing: 0) {
            pill(.draft)
            pill(.review)
        }
        .padding(3)
        .background(alignment: mode == .review ? .trailing : .leading) {
            Capsule()
                .fill(Color.qiehePrimary)
                .matchedGeometryEffect(id: "mode_pill", in: pillNS)
                .padding(3)
                .frame(width: 126)
        }
        .background(Capsule().fill(Color(.systemGray6)))
        .padding(.top, 12)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private func pill(_ m: ChatMode) -> some View {
        Button {
            setMode(m)
        } label: {
            Text(m.label)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(mode == m ? .white : .secondary)
                .frame(width: 120, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func setMode(_ m: ChatMode) {
        guard mode != m else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { mode = m }

        // 切换模式：清空会话 + 重置全部状态
        items.removeAll()
        fields = ContractField.all
        pendingFieldIndex = nil
        reviewContractText = nil
        reviewStance = nil
        reviewStarted = false

        if m == .draft {
            items.append(ai("请描述你的租赁需求，比如：北京租房，月租5000，押一付三，租一年。"))
        } else {
            items.append(ai("请上传或粘贴需要审核的合同文本。"))
        }
    }

    // MARK: - Scroll area

    private var scrollArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    modePill.padding(.bottom, 8)
                    ForEach(items) { item in
                        itemView(item).id(item.id)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .onChange(of: items.count) { _, _ in
                if let last = items.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }

    // MARK: - Item view

    @ViewBuilder
    private func itemView(_ item: ChatItem) -> some View {
        switch item.kind {
        case .text(let t):          textBubble(t, fromUser: item.isUser)
        case .fieldPanel:           fieldPanelCard
        case .contractPreview:      contractPreviewCard
        case .contractExport:       exportButton("导出 PDF", icon: "square.and.arrow.up") { exportPDF() }
        case .stancePicker:         stancePickerCard
        case .startReview:          startReviewButton
        case .reviewStep(let s):    reviewStepRow(s)
        case .riskSummary:          riskSummaryCard
        case .riskCard(let r):      RiskCard(risk: r)
        case .reviewExport:         exportButton("导出审查报告", icon: "doc.plaintext") { exportReport() }
        }
    }

    // MARK: - Text bubble

    private func textBubble(_ text: String, fromUser: Bool) -> some View {
        HStack {
            if fromUser { Spacer() }
            Text(text)
                .font(.body)
                .padding(12)
                .background(fromUser ? Color.qiehePrimary.opacity(0.15) : Color(.systemGray6))
                .cornerRadius(12)
                .frame(maxWidth: 280, alignment: fromUser ? .trailing : .leading)
            if !fromUser { Spacer() }
        }
    }

    private func ai(_ s: String) -> ChatItem { ChatItem(isUser: false, kind: .text(s)) }
    private func user(_ s: String) -> ChatItem { ChatItem(isUser: true, kind: .text(s)) }

    // MARK: - Input bar

    private var inputBar: some View {
        HStack(spacing: 10) {
            Button { showAttachSheet = true } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.qiehePrimary)
            }
            .actionSheet(isPresented: $showAttachSheet) {
                ActionSheet(title: Text("添加内容"), buttons: [
                    .default(Text("拍照"))      { showCameraAlert = true },
                    .default(Text("相册"))      { showCameraAlert = true },
                    .default(Text("文件"))      { showFileAlert = true },
                    .default(Text("粘贴文本"))   { showPasteTextSheet = true },
                    .cancel()
                ])
            }

            TextField(inputPlaceholder, text: $input)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .submitLabel(.send)
                .onSubmit(sendMessage)

            Button(action: sendMessage) {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
                    .frame(width: 38, height: 38)
                    .background(input.isEmpty ? Color.secondary.opacity(0.3) : Color.qiehePrimary)
                    .cornerRadius(10)
            }
            .disabled(input.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var disclaimer: some View {
        Text("AI 辅助工具，不替代律师")
            .font(.caption2)
            .foregroundColor(.secondary)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity)
    }

    // MARK: - Paste text sheet

    private var pasteTextSheet: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TextEditor(text: $pasteBuffer)
                    .font(.body)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    .frame(maxHeight: 400)
                Button {
                    let text = pasteBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
                    showPasteTextSheet = false
                    pasteBuffer = ""
                    if !text.isEmpty { sendUserText(text) }
                } label: {
                    Text("发送")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.qiehePrimary)
                        .cornerRadius(10)
                }
                Spacer()
            }
            .padding(20)
            .navigationTitle("粘贴文本")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("取消") {
                        showPasteTextSheet = false
                        pasteBuffer = ""
                    }
                }
            }
        }
    }

    // MARK: - Send (通用)

    private func sendMessage() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, mode != nil else { return }
        input = ""
        sendUserText(text)
    }

    private func sendUserText(_ text: String) {
        items.append(user(text))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            routeUserInput(text)
        }
    }

    private func routeUserInput(_ text: String) {
        switch mode {
        case .draft:  handleDraftInput(text)
        case .review: handleReviewInput(text)
        case .none:   break
        }
    }

    // MARK: - 生成合同流

    private func handleDraftInput(_ text: String) {
        let beforeFilled = fields.filter { $0.isFilled }
        parseDraftFields(text)
        let afterFilled = fields.filter { $0.isFilled }

        let filledCount = afterFilled.count
        let total = fields.count

        if filledCount == total {
            // 全部填满 → 一次性出预览+导出
            removeStaleDraftItems()
            items.append(ai("所有字段已齐，为你生成合同草稿。"))
            items.append(ChatItem(isUser: false, kind: .contractPreview))
            items.append(ChatItem(isUser: false, kind: .contractExport))
        } else {
            let newlyFilled = afterFilled.filter { after in !beforeFilled.contains { $0.id == after.id } }
            let list = newlyFilled.map { "\($0.title)=\($0.value)" }.joined(separator: "、")
            var reply: String
            if newlyFilled.isEmpty {
                reply = "未能识别关键字段，请补充：\(pendingFieldsText)。"
            } else {
                reply = "已识别 \(newlyFilled.count) 个字段（\(list)）。还需：\(pendingFieldsText)。"
            }
            removeStaleDraftItems()
            items.append(ai(reply))
            items.append(ChatItem(isUser: false, kind: .fieldPanel))
        }
    }

    /// 删除旧的字段面板 / 预览 / 导出，避免堆积
    private func removeStaleDraftItems() {
        items.removeAll { item in
            switch item.kind {
            case .fieldPanel, .contractPreview, .contractExport:
                return true
            default:
                return false
            }
        }
    }

    private var pendingFieldsText: String {
        fields.filter { !$0.isFilled }.map { $0.title }.joined(separator: "、")
    }

    // MARK: - Mock 字段解析（关键词匹配，稳定版）

    private func parseDraftFields(_ text: String) {
        func set(_ id: String, _ v: String) {
            guard let idx = fields.firstIndex(where: { $0.id == id }), fields[idx].value.isEmpty else { return }
            fields[idx].value = v
        }
        func currentRentValue() -> String? {
            let v = fields.first(where: { $0.id == "rent" })?.value
            if let v, !v.isEmpty { return v.replacingOccurrences(of: "元", with: "") }
            return nil
        }
        let t = text

        // 租金
        if fields.first(where: { $0.id == "rent" })!.value.isEmpty {
            if let r = t.range(of: "\\d{3,5}\\s*(元|块|rmb)?", options: .regularExpression) {
                let token = String(t[r])
                if let d = token.range(of: "\\d{3,5}", options: .regularExpression) {
                    set("rent", String(token[d]) + "元")
                }
            } else if t.contains("五千") {
                set("rent", "5000元")
            }
        }

        // 押金 + 付款周期
        let rentVal = currentRentValue()
        if t.contains("押一付三") {
            if let v = rentVal { set("deposit", v + "元") }
            set("paymentCycle", "季付")
        } else if t.contains("押一付一") {
            if let v = rentVal { set("deposit", v + "元") }
            set("paymentCycle", "月付")
        } else if t.contains("押二付三") {
            if let v = rentVal, let n = Int(v) { set("deposit", "\(n * 2)元") }
            set("paymentCycle", "季付")
        } else if t.contains("押金"), let n = firstNumber(after: "押金", in: t) {
            set("deposit", n + "元")
        }

        // 地址（城市）
        let cityList = ["北京", "上海", "广州", "深圳", "杭州", "成都", "南京", "武汉", "苏州", "天津"]
        if fields.first(where: { $0.id == "address" })!.value.isEmpty,
           let c = cityList.first(where: { t.contains($0) }) {
            set("address", c + "市")
        }

        // 租期
        if fields.first(where: { $0.id == "term" })!.value.isEmpty {
            if t.contains("一年") || t.contains("1年") {
                set("term", "1年")
            } else if t.contains("两年") || t.contains("2年") {
                set("term", "2年")
            } else if let r = t.range(of: "\\d+\\s*(年|个月|月)", options: .regularExpression) {
                set("term", String(t[r]))
            }
        }

        // 维修责任
        if t.contains("维修") || t.contains("自然损坏") {
            if t.contains("房东修") || t.contains("甲方修") || t.contains("甲方维修") {
                set("maintenance", "非乙方人为损坏由甲方负责维修，并在24小时内到场。")
            } else {
                set("maintenance", "房屋自然损耗及非乙方原因故障由甲方承担维修费用。")
            }
        }

        // 提前解约
        if t.contains("提前退") || t.contains("提前解约") || t.contains("随时退") {
            set("earlyTermination", "需提前30天书面通知对方，并支付1个月租金作为补偿。")
        }

        // 违约责任
        if t.contains("违约金") || t.contains("违约") || t.contains("提前终止") {
            set("breach", "未经对方书面同意单方解约的，违约方应支付1个月租金作为违约金。")
        }
    }

    /// 在 keyword 后面第一个出现的数字
    private func firstNumber(after keyword: String, in text: String) -> String? {
        let pattern = "\(keyword)\\s*(\\d+)"
        guard let r = text.range(of: pattern, options: .regularExpression) else { return nil }
        let token = String(text[r])
        if let d = token.range(of: "\\d+", options: .regularExpression) { return String(token[d]) }
        return nil
    }

    // MARK: - 字段编辑（TextField alert）

    private var editingFieldTitle: String {
        guard let i = pendingFieldIndex, i < fields.count else { return "编辑字段" }
        return "编辑：\(fields[i].title)"
    }

    private func handleFieldRowTapped(_ idx: Int) {
        pendingFieldIndex = idx
        fieldEditorText = fields[idx].value
        showFieldEditor = true
    }

    private func commitFieldEditing() {
        guard let i = pendingFieldIndex else { return }
        fields[i].value = fieldEditorText.trimmingCharacters(in: .whitespaces)
        pendingFieldIndex = nil
        let filledCount = fields.filter { $0.isFilled }.count
        let total = fields.count
        removeStaleDraftItems()
        if filledCount == total {
            items.append(ai("已更新【\(fields[i].title)】，所有字段已齐，为你生成合同草稿。"))
            items.append(ChatItem(isUser: false, kind: .contractPreview))
            items.append(ChatItem(isUser: false, kind: .contractExport))
        } else {
            items.append(ai("已更新【\(fields[i].title)】（\(filledCount)/\(total)）。还需：\(pendingFieldsText)。"))
            items.append(ChatItem(isUser: false, kind: .fieldPanel))
        }
    }

    // MARK: - 字段完整度卡片（内嵌版，替代原来的 sheet）

    private var fieldPanelCard: some View {
        let filledCount = fields.filter { $0.isFilled }.count
        let total = fields.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("字段完整度").font(.subheadline).fontWeight(.semibold)
                Spacer()
                Text("\(filledCount)/\(total)").font(.caption).foregroundColor(.secondary)
            }
            ProgressView(value: Double(filledCount), total: Double(total))
                .tint(.qiehePrimary)

            ForEach(Array(fields.enumerated()), id: \.element.id) { idx, field in
                Button {
                    handleFieldRowTapped(idx)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: field.isFilled ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(field.isFilled ? .fieldFilled : .fieldUnfilled)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(field.title)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.primary)
                            Text(field.isFilled ? field.value : "未填写")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(10)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }.buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(.systemGray4), lineWidth: 0.5))
    }

    // MARK: - 合同预览卡片

    private var contractPreviewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("合同预览").font(.subheadline).fontWeight(.semibold)
            Text(previewText)
                .font(.system(.caption, design: .monospaced))
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(8)
        }
        .padding(12)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(.systemGray4), lineWidth: 0.5))
    }

    private var previewText: String {
        func v(_ id: String) -> String {
            fields.first { $0.id == id }?.value.isEmpty == false
                ? fields.first { $0.id == id }!.value : "______"
        }
        return """
        房屋租赁合同
        出租方：\(v("lessor"))  承租方：\(v("lessee"))
        地址：\(v("address"))
        租期：\(v("term"))  月租：\(v("rent"))

        押金：\(v("deposit"))  付款：\(v("paymentCycle"))
        维修：\(v("maintenance"))
        提前解约：\(v("earlyTermination"))
        违约：\(v("breach"))
        其他：\(v("others"))
        """
    }

    // MARK: - 审核模式流

    private func handleReviewInput(_ text: String) {
        if reviewContractText == nil {
            // 第一次输入 → 当合同文本
            reviewContractText = text
            items.append(ai("已收到合同文本，请确认你的立场："))
            items.append(ChatItem(isUser: false, kind: .stancePicker))
        } else if reviewStance == nil {
            // 立场还没选，再输入也当文本追问
            items.append(ai("收到补充。请先选择立场，再点下方开始审查。"))
        } else {
            // 已经选了立场审查没启动或已启动 → 自由追问（mock）
            items.append(ai("这个问题我会在审查报告完成后继续回复你。先看看上方风险卡吧～"))
        }
    }

    private var stancePickerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("你的立场").font(.subheadline).fontWeight(.semibold)
            HStack(spacing: 8) {
                ForEach(Stance.allCases, id: \.self) { s in
                    Button {
                        selectStance(s)
                    } label: {
                        Label(s.rawValue, systemImage: s.icon)
                            .font(.caption)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(reviewStance == s ? Color.qiehePrimary.opacity(0.15) : Color(.systemGray6))
                            .foregroundColor(reviewStance == s ? .qiehePrimary : .primary)
                            .cornerRadius(8)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(.systemGray4), lineWidth: 0.5))
    }

    private func selectStance(_ s: Stance) {
        guard reviewStance == nil else { return }  // 选了就不能改
        reviewStance = s
        // 先删旧的 picker 和 startReview（避免重复）
        items.removeAll { item in
            switch item.kind { case .stancePicker, .startReview: return true; default: return false }
        }
        items.append(ai("你是\(s.rawValue)，确认开始审查吗？"))
        items.append(ChatItem(isUser: false, kind: .startReview))
    }

    private var startReviewButton: some View {
        Button(action: startReviewFlow) {
            Text("开始审查")
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.qiehePrimary)
                .cornerRadius(10)
        }
    }

    private func startReviewFlow() {
        guard !reviewStarted else { return }
        reviewStarted = true
        let stepDelay: Double = 0.6

        // 先删掉旧的 startReview 按钮和各种 stale
        items.removeAll { item in
            switch item.kind {
            case .stancePicker, .startReview:
                return true
            default:
                return false
            }
        }

        let steps = ["识别文字", "切分条款", "检查风险", "生成报告"]
        for (i, s) in steps.enumerated() {
            let index = i
            DispatchQueue.main.asyncAfter(deadline: .now() + stepDelay * Double(index) + 0.2) {
                if index < steps.count - 1 {
                    items.append(ChatItem(isUser: false, kind: .reviewStep(s)))
                } else {
                    items.append(ChatItem(isUser: false, kind: .riskSummary))
                    for r in mockRisks { items.append(ChatItem(isUser: false, kind: .riskCard(r))) }
                    items.append(ChatItem(isUser: false, kind: .reviewExport))
                }
            }
        }
    }

    private func reviewStepRow(_ s: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 16))
                .foregroundColor(.qiehePrimary)
            Text(s)
                .font(.subheadline)
                .foregroundColor(.primary)
            Spacer()
            Image(systemName: "ellipsis")
                .foregroundColor(.secondary)
        }
        .padding(8)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }

    // MARK: - 风险结论摘要

    private var riskSummaryCard: some View {
        let high = mockRisks.filter { $0.level == .high }.count
        let medium = mockRisks.filter { $0.level == .medium }.count
        let low = mockRisks.filter { $0.level == .low }.count

        return VStack(spacing: 10) {
            Text("审查结论")
                .font(.subheadline)
                .fontWeight(.semibold)
            Text("发现 \(high) 个高风险、\(medium) 个需确认、\(low) 个低风险")
                .font(.caption)
                .foregroundColor(.secondary)
            HStack(spacing: 16) {
                dot(.riskRed, high)
                dot(.riskOrange, medium)
                dot(.riskGreen, low)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    private func dot(_ color: Color, _ count: Int) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text("\(count)").font(.headline)
        }
    }

    // MARK: - 通用导出按钮

    private func exportButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                Text(title)
            }
            .font(.subheadline)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.qiehePrimary)
            .cornerRadius(10)
        }
    }

    fileprivate func exportPDF() {
        let preview = ContractPreviewView(fields: fields)
        preview.exportPDF()
    }

    private func exportReport() {
        let stance = reviewStance ?? .neutral
        var s = "契合 · 合同审查报告\n立场：\(stance.rawValue)\n\n"
        for r in mockRisks {
            s += "[\(r.level.rawValue)] \(r.title)\n原文：\(r.quote)\n白话：\(r.plainLanguage)\n建议：\(r.suggestion)\n\n"
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("审查报告.txt")
        try? s.write(to: url, atomically: true, encoding: .utf8)
        let vc = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.rootViewController?
            .present(vc, animated: true)
    }
}
