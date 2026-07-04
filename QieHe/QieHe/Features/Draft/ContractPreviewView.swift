import SwiftUI
import PDFKit

struct ContractPreviewView: View {
    let fields: [ContractField]

    private func value(_ id: String) -> String {
        fields.first { $0.id == id }?.value.isEmpty == false
            ? fields.first { $0.id == id }!.value
            : "______"
    }

    private var contractText: String {
        """
        房屋租赁合同

        出租方（甲方）：\(value("lessor"))
        承租方（乙方）：\(value("lessee"))

        第一条 房屋地址
        甲方将位于 \(value("address")) 的房屋出租给乙方使用。

        第二条 租赁期限
        租赁期自 \(value("term"))。

        第三条 租金及支付方式
        月租金为人民币 \(value("rent")) 元，按 \(value("paymentCycle")) 支付。
        押金为人民币 \(value("deposit")) 元。

        第四条 维修责任
        \(value("maintenance"))。

        第五条 提前解约
        \(value("earlyTermination"))。

        第六条 违约责任
        \(value("breach"))。

        第七条 其他约定
        \(value("others"))。

        甲方（签字）：__________    乙方（签字）：__________
        日期：__________
        """
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("合同预览")
                .font(.headline)
                .padding(20)

            ScrollView {
                Text(contractText)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.primary)
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color(.systemGray6))
            .cornerRadius(12)
            .padding(.horizontal, 20)

            Button {
                exportPDF()
            } label: {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                    Text("导出 PDF")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.qiehePrimary)
                .cornerRadius(10)
            }
            .padding(20)
        }
        .background(Color(.systemBackground))
    }

    func exportPDF() {
        let formatter = UISimpleTextPrintFormatter(text: contractText)
        let renderer = UIPrintPageRenderer()
        renderer.addPrintFormatter(formatter, startingAtPageAt: 0)

        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842)
        renderer.setValue(NSValue(cgRect: pageRect), forKey: "paperRect")
        renderer.setValue(NSValue(cgRect: pageRect.insetBy(dx: 40, dy: 40)), forKey: "printableRect")

        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, pageRect, nil)
        for i in 0...renderer.numberOfPages {
            UIGraphicsBeginPDFPage()
            renderer.drawPage(at: i, in: pageRect)
        }
        UIGraphicsEndPDFContext()

        if let pdf = data as Data? {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("租赁合同.pdf")
            try? pdf.write(to: url)
            let vc = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first?.windows.first?.rootViewController?
                .present(vc, animated: true)
        }
    }
}
