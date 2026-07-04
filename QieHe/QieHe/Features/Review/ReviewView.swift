import SwiftUI

struct ReviewView: View {
    @State private var stance: Stance = .lessee
    @State private var stage: ReviewStage = .upload
    @State private var contractText: String = "本合同由甲方将位于北京市朝阳区XX路XX号房屋出租给乙方..."
    @State private var steps: [ProcessingStep] = [
        ProcessingStep(text: "识别文字", isDone: false),
        ProcessingStep(text: "切分条款", isDone: false),
        ProcessingStep(text: "检查风险", isDone: false),
        ProcessingStep(text: "生成报告", isDone: false)
    ]

    var body: some View {
        NavigationStack {
            Group {
                switch stage {
                case .upload:
                    uploadView
                case .processing:
                    processingView
                case .result:
                    resultView
                }
            }
            .navigationTitle("审核租赁合同")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Upload View

    private var uploadView: some View {
        VStack(alignment: .leading, spacing: 0) {
            stancePicker
                .padding(.horizontal, 20)
                .padding(.top, 20)

            Divider().padding(.vertical, 16)

            uploadOptions
                .padding(.horizontal, 20)

            Text("合同原文预览")
                .font(.headline)
                .padding(.horizontal, 20)
                .padding(.top, 24)

            Text(contractText)
                .font(.system(.body, design: .monospaced))
                .padding(16)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding(.horizontal, 20)
                .padding(.top, 10)

            Spacer()

            Button(action: startProcessing) {
                Text("开始审核")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.qiehePrimary)
                    .cornerRadius(10)
            }
            .padding(20)
        }
    }

    private var stancePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("你的立场")
                .font(.headline)
            HStack(spacing: 10) {
                ForEach(Stance.allCases, id: \.self) { s in
                    Button {
                        stance = s
                    } label: {
                        Label(s.rawValue, systemImage: s.icon)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(stance == s ? Color.qiehePrimary.opacity(0.15) : Color(.systemGray6))
                            .foregroundColor(stance == s ? .qiehePrimary : .primary)
                            .cornerRadius(8)
                    }
                }
            }
        }
    }

    private var uploadOptions: some View {
        HStack(spacing: 12) {
            uploadButton(icon: "camera", title: "拍照") { stage = .upload; contractText = sampleText() }
            uploadButton(icon: "folder", title: "选文件") { contractText = sampleText(); startProcessing() }
            uploadButton(icon: "doc.on.clipboard", title: "粘贴文本") { contractText = sampleText(); startProcessing() }
        }
    }

    private func uploadButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(.qiehePrimary)
                Text(title)
                    .font(.caption)
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(Color(.systemGray6))
            .cornerRadius(10)
        }
    }

    // MARK: - Processing View

    private var processingView: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 60))
                .foregroundColor(.qiehePrimary)
                .symbolEffect(.pulse)

            ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                HStack(spacing: 14) {
                    Image(systemName: step.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundColor(step.isDone ? .riskGreen : .secondary)
                    Text(step.text)
                        .font(.body)
                        .foregroundColor(step.isDone ? .primary : .secondary)
                    Spacer()
                }
                .padding(.horizontal, 40)
            }
            Spacer()
        }
    }

    // MARK: - Result View

    private var resultView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                contractPreview
                ForEach(mockRisks) { risk in
                    RiskCard(risk: risk)
                }
                Button(action: exportReport) {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text("导出审查报告")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.qiehePrimary)
                    .cornerRadius(10)
                }
                .padding(.vertical, 8)
            }
            .padding(20)
        }
    }

    private var summaryCard: some View {
        let high = mockRisks.filter { $0.level == .high }.count
        let medium = mockRisks.filter { $0.level == .medium }.count
        let low = mockRisks.filter { $0.level == .low }.count

        return VStack(spacing: 10) {
            Text("审查结论")
                .font(.headline)
            Text("发现 \(high) 个高风险、\(medium) 个需确认、\(low) 个低风险")
                .font(.subheadline)
                .foregroundColor(.secondary)
            HStack(spacing: 16) {
                countDot(color: .riskRed, count: high)
                countDot(color: .riskOrange, count: medium)
                countDot(color: .riskGreen, count: low)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    private func countDot(color: Color, count: Int) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text("\(count)").font(.headline)
        }
    }

    private var contractPreview: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("合同原文")
                .font(.headline)
            Text(contractText)
                .font(.system(.subheadline, design: .monospaced))
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(10)
        }
    }

    // MARK: - Actions

    private func startProcessing() {
        stage = .processing
        let stepDuration: Double = 0.5
        for i in 0..<steps.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + stepDuration * Double(i) + 0.2) {
                withAnimation { steps[i].isDone = true }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + stepDuration * Double(steps.count) + 0.4) {
            withAnimation { stage = .result }
        }
    }

    private func exportReport() {
        let report = buildReportText()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("审查报告.txt")
        try? report.write(to: url, atomically: true, encoding: .utf8)
        let vc = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.rootViewController?
            .present(vc, animated: true)
    }

    private func buildReportText() -> String {
        var s = "契合 · 合同审查报告\n立场：\(stance.rawValue)\n\n"
        for risk in mockRisks {
            s += "[\(risk.level.rawValue)] \(risk.title)\n原文：\(risk.quote)\n白话：\(risk.plainLanguage)\n建议：\(risk.suggestion)\n\n"
        }
        return s
    }

    private func sampleText() -> String {
        "甲方将位于北京市朝阳区XX路XX号房屋出租给乙方，月租5000元，押一付三。任何一方提前终止合同，需向对方支付剩余租期总租金20%的违约金。租赁期间，房屋及设施的维修由责任方承担。"
    }
}

// MARK: - Risk Card

struct RiskCard: View {
    let risk: RiskCardData
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Circle()
                    .fill(risk.level.color)
                    .frame(width: 10, height: 10)
                Text(risk.level.rawValue)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(risk.level.color)
                Spacer()
                Text(risk.title)
                    .font(.headline)
            }

            Text("“\(risk.quote)”")
                .font(.subheadline)
                .italic()
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .cornerRadius(8)

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "eye")
                    .foregroundColor(.qiehePrimary)
                Text(risk.plainLanguage)
                    .font(.subheadline)
            }

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "lightbulb")
                    .foregroundColor(.riskOrange)
                Text(risk.suggestion)
                    .font(.subheadline)
            }

            Button {
                UIPasteboard.general.string = risk.suggestion
                copied = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
            } label: {
                Label(copied ? "已复制" : "复制修改建议", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .font(.caption)
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background(Color.qiehePrimary.opacity(0.1))
            .foregroundColor(.qiehePrimary)
            .cornerRadius(8)
        }
        .padding(16)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(.systemGray4), lineWidth: 0.5)
        )
    }
}

#Preview {
    ReviewView()
}
