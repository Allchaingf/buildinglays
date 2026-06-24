//
//  Bridges.swift
//  BuildingLays
//
//  UIKit interop: photo picker, share sheet, and PDF report generation.
//

import SwiftUI
import UIKit

// MARK: - Image picker (camera + library)

struct ImagePicker: UIViewControllerRepresentable {
    var sourceType: UIImagePickerController.SourceType = .photoLibrary
    var onPicked: (UIImage) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        // Fall back to library if the requested source isn't available (e.g. simulator camera).
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(sourceType) ? sourceType : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onPicked(image) }
            parent.presentationMode.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

/// A small sheet that offers Camera or Library and returns compressed Data.
struct PhotoSourceSheet: View {
    @Binding var imageData: Data?
    @Environment(\.presentationMode) private var presentationMode
    @State private var showPicker = false
    @State private var source: UIImagePickerController.SourceType = .photoLibrary

    var body: some View {
        VStack(spacing: 14) {
            Capsule().fill(Theme.border).frame(width: 40, height: 5).padding(.top, 8)
            Text("Add Photo").font(.blHeadline).foregroundColor(Theme.textTitle)
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                PrimaryButton(title: "Take Photo", icon: "camera.fill") {
                    source = .camera; showPicker = true
                }
            }
            ActionButton(title: "Choose from Library", icon: "photo.fill") {
                source = .photoLibrary; showPicker = true
            }
            GhostButton(title: "Cancel", color: Theme.textMuted) {
                presentationMode.wrappedValue.dismiss()
            }
        }
        .padding(20)
        .background(Theme.card.ignoresSafeArea())
        .sheet(isPresented: $showPicker) {
            ImagePicker(sourceType: source) { image in
                imageData = ImageTools.compress(image)
                presentationMode.wrappedValue.dismiss()
            }
        }
    }
}

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - PDF report

enum ReportBuilder {
    static func makePDF(area: Area, result: PavingResult, vm: AppViewModel,
                        sections: Set<String>) -> URL? {
        let pageW: CGFloat = 595, pageH: CGFloat = 842   // A4 @72dpi
        let margin: CGFloat = 40
        let format = UIGraphicsPDFRendererFormat()
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH),
                                             format: format)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("BuildingLays-\(safe(area.title)).pdf")

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin

                // Header band
                let band = CGRect(x: 0, y: 0, width: pageW, height: 96)
                UIColor(hexString: "#1F6FE0").setFill()
                UIBezierPath(rect: band).fill()
                draw("Building Lays", at: CGPoint(x: margin, y: 26), font: .boldSystemFont(ofSize: 24), color: .white)
                draw("Paving Report — \(area.title)", at: CGPoint(x: margin, y: 58),
                     font: .systemFont(ofSize: 13), color: UIColor.white.withAlphaComponent(0.9))
                y = 120

                let df = DateFormatter(); df.dateStyle = .medium
                draw("Generated \(df.string(from: Date()))   •   Use: \(area.useType.rawValue)   •   Status: \(area.status.rawValue)",
                     at: CGPoint(x: margin, y: y), font: .systemFont(ofSize: 11), color: .darkGray)
                y += 28

                func section(_ title: String) {
                    if y > pageH - 120 { ctx.beginPage(); y = margin }
                    UIColor(hexString: "#102A4A").setFill()
                    draw(title, at: CGPoint(x: margin, y: y), font: .boldSystemFont(ofSize: 15),
                         color: UIColor(hexString: "#102A4A"))
                    y += 6
                    let line = UIBezierPath(rect: CGRect(x: margin, y: y + 14, width: pageW - margin*2, height: 1.2))
                    UIColor(hexString: "#C9DCEF").setFill(); line.fill()
                    y += 26
                }
                func row(_ k: String, _ v: String) {
                    if y > pageH - 70 { ctx.beginPage(); y = margin }
                    draw(k, at: CGPoint(x: margin, y: y), font: .systemFont(ofSize: 12),
                         color: UIColor(hexString: "#44587A"))
                    draw(v, at: CGPoint(x: pageW/2, y: y), font: .boldSystemFont(ofSize: 12),
                         color: UIColor(hexString: "#14315C"))
                    y += 22
                }

                if sections.contains("Area") {
                    section("Area & Pattern")
                    row("Dimensions", "\(area.length.fmt(1)) × \(area.width.fmt(1)) \(vm.units.lengthUnit)  (\(area.shape.rawValue))")
                    row("Paved area", result.areaM2.m2())
                    row("Paver size", area.paverSize.rawValue)
                    row("Pattern", area.pattern.rawValue)
                }
                if sections.contains("Pie") {
                    section("Build-up (Pie)")
                    row("Dig depth", "\(Int(area.digDepth)) mm")
                    row("Sub-base", "\(Int(area.subBaseThickness)) mm")
                    row("Bedding", "\(Int(area.bedThickness)) mm (\(area.beddingType))")
                    row("Geotextile", area.geotextile ? "Yes" : "No")
                    row("Fall", "\(Int(area.fallPerMetre)) mm/m — \(PavingEngine.drainageSummary(area))")
                    row("Edges", "\(area.edgeType)\(area.haunching ? " + haunch" : "")")
                }
                if sections.contains("Tonnage") {
                    section("Quantities & Tonnage")
                    row("Pavers (incl. waste)", "\(result.paverTotal) pcs")
                    row("Cut pavers", "\(result.cutPavers) pcs")
                    row("Sub-base", result.subBaseTonnes.tonnes())
                    row("Bedding sand", result.beddingTonnes.tonnes())
                    row("Joint sand", result.jointSandTonnes.tonnes())
                    row("Edge restraint", "\(result.edgeMetres.fmt(1)) m")
                }
                if sections.contains("Cost") {
                    section("Cost Estimate")
                    row("Pavers", vm.money(result.paverCost))
                    row("Sub-base", vm.money(result.subBaseCost))
                    row("Sand", vm.money(result.sandCost))
                    row("Edges", vm.money(result.edgeCost))
                    row("Drainage", vm.money(result.drainageCost))
                    row("Contingency (10%)", vm.money(result.contingency))
                    row("TOTAL", vm.money(result.grandTotal))
                }
                if sections.contains("Defects") && !area.defects.isEmpty {
                    section("Defects")
                    for d in area.defects {
                        row(d.issueType + " (sev \(d.severity))", d.fixAction.isEmpty ? d.caption : d.fixAction)
                    }
                }

                // Footer
                draw("Generated locally by Building Lays — no account, data stays on device.",
                     at: CGPoint(x: margin, y: pageH - 40), font: .systemFont(ofSize: 9), color: .lightGray)
            }
            return url
        } catch {
            print("PDF error: \(error)")
            return nil
        }
    }

    private static func draw(_ text: String, at point: CGPoint, font: UIFont, color: UIColor) {
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        text.draw(at: point, withAttributes: attrs)
    }
    private static func safe(_ s: String) -> String {
        s.components(separatedBy: CharacterSet.alphanumerics.inverted).joined(separator: "-")
    }
}
