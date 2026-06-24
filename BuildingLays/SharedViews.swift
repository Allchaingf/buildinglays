//
//  SharedViews.swift
//  BuildingLays
//
//  Thematic visual components shared across splash, onboarding and the main app:
//  animated paver fields, the build-up cross-section, slope/water arrows,
//  a readiness ring and a finger-signature canvas. All pure SwiftUI (iOS 14).
//

import SwiftUI

// MARK: - Paver field (the "lay-pattern" visual)

struct PaverTile: Identifiable {
    let id = UUID()
    var center: CGPoint
    var size: CGSize
    var angle: Double
    var isEdge: Bool
    var order: Int
}

enum PaverPlanner {
    /// Generate tiles for a pattern inside `size`. `cell` ≈ small paver width.
    static func tiles(pattern: PatternType, in size: CGSize, cell: CGFloat) -> [PaverTile] {
        switch pattern {
        case .stretcher:   return stretcher(in: size, cell: cell)
        case .basketweave: return basketweave(in: size, cell: cell)
        case .herringbone: return herringbone(in: size, cell: cell)
        }
    }

    private static func stretcher(in size: CGSize, cell: CGFloat) -> [PaverTile] {
        var tiles: [PaverTile] = []
        let bw = cell * 2.0, bh = cell
        let rows = Int(ceil(size.height / bh)) + 1
        let cols = Int(ceil(size.width / bw)) + 2
        var order = 0
        for r in 0..<rows {
            let y = CGFloat(r) * bh + bh / 2
            let offset: CGFloat = (r % 2 == 0) ? 0 : bw / 2
            for c in 0..<cols {
                let x = CGFloat(c) * bw - offset + bw / 2
                let edge = x < bw || x > size.width - bw || y < bh || y > size.height - bh
                tiles.append(PaverTile(center: CGPoint(x: x, y: y),
                                       size: CGSize(width: bw - 2, height: bh - 2),
                                       angle: 0, isEdge: edge, order: order)); order += 1
            }
        }
        return tiles
    }

    private static func basketweave(in size: CGSize, cell: CGFloat) -> [PaverTile] {
        var tiles: [PaverTile] = []
        let block = cell * 2.0
        let cols = Int(ceil(size.width / block)) + 1
        let rows = Int(ceil(size.height / block)) + 1
        var order = 0
        for r in 0..<rows {
            for c in 0..<cols {
                let ox = CGFloat(c) * block, oy = CGFloat(r) * block
                let horizontal = (r + c) % 2 == 0
                let edge = ox < block || ox > size.width - block || oy < block || oy > size.height - block
                if horizontal {
                    for k in 0..<2 {
                        let y = oy + CGFloat(k) * (block/2) + block/4
                        tiles.append(PaverTile(center: CGPoint(x: ox + block/2, y: y),
                                               size: CGSize(width: block - 3, height: block/2 - 3),
                                               angle: 0, isEdge: edge, order: order)); order += 1
                    }
                } else {
                    for k in 0..<2 {
                        let x = ox + CGFloat(k) * (block/2) + block/4
                        tiles.append(PaverTile(center: CGPoint(x: x, y: oy + block/2),
                                               size: CGSize(width: block/2 - 3, height: block - 3),
                                               angle: 0, isEdge: edge, order: order)); order += 1
                    }
                }
            }
        }
        return tiles
    }

    /// Column-band herringbone: vertical bands of 45°-rotated pavers, mirrored
    /// band-to-band so the classic zig-zag seam appears.
    private static func herringbone(in size: CGSize, cell: CGFloat) -> [PaverTile] {
        var tiles: [PaverTile] = []
        let bl = cell * 2.2, bw = cell
        let bandW = bl * 0.72
        let stepY = bw * 1.42
        let bands = Int(ceil(size.width / bandW)) + 2
        let perBand = Int(ceil(size.height / stepY)) + 2
        var order = 0
        for b in 0..<bands {
            let angle: Double = (b % 2 == 0) ? 45 : -45
            let x = CGFloat(b) * bandW + bandW / 2
            for k in 0..<perBand {
                let y = CGFloat(k) * stepY + (b % 2 == 0 ? 0 : stepY/2) + stepY/2
                let edge = x < bandW || x > size.width - bandW || y < stepY || y > size.height - stepY
                tiles.append(PaverTile(center: CGPoint(x: x, y: y),
                                       size: CGSize(width: bl, height: bw),
                                       angle: angle, isEdge: edge, order: order)); order += 1
            }
        }
        return tiles
    }
}

struct PaverFieldView: View {
    var pattern: PatternType
    var cell: CGFloat = 16
    var reveal: Double = 1            // 0...1 progressive appearance
    var showCuts: Bool = false        // highlight edge cuts in orange
    var tileColor: Color = Theme.stone

    var body: some View {
        GeometryReader { geo in
            let tiles = PaverPlanner.tiles(pattern: pattern, in: geo.size, cell: cell)
            let count = max(tiles.count, 1)
            ZStack {
                ForEach(tiles) { tile in
                    let shown = Double(tile.order) / Double(count) <= reveal
                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                        .fill(fill(for: tile))
                        .overlay(
                            RoundedRectangle(cornerRadius: 2.5).stroke(Theme.stoneDeep.opacity(0.45), lineWidth: 0.8)
                        )
                        .frame(width: tile.size.width, height: tile.size.height)
                        .rotationEffect(.degrees(tile.angle))
                        .position(tile.center)
                        .opacity(shown ? 1 : 0)
                        .scaleEffect(shown ? 1 : 0.4)
                        .animation(.spring(response: 0.5, dampingFraction: 0.7)
                                    .delay(Double(tile.order) * 0.004), value: reveal)
                }
            }
            .clipped()
        }
    }

    private func fill(for tile: PaverTile) -> LinearGradient {
        if showCuts && tile.isEdge {
            return LinearGradient(gradient: Gradient(colors: [Theme.actionSoft, Theme.action]),
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        return LinearGradient(gradient: Gradient(colors: [tileColor.opacity(0.95), Theme.stoneDeep]),
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Build-up cross-section ("the paving pie")

struct CrossSectionView: View {
    var area: Area
    var animated: Bool = true
    @State private var grow = false

    private struct Layer { var name: String; var mm: Double; var color: Color; var hatch: Bool }

    private var layers: [Layer] {
        [
            Layer(name: "Pavers", mm: 50, color: Theme.stone, hatch: false),
            Layer(name: "Bedding", mm: max(area.bedThickness, 1), color: Theme.secondary, hatch: false),
            Layer(name: "Sub-base", mm: max(area.subBaseThickness, 1), color: Theme.primary, hatch: false),
            Layer(name: area.geotextile ? "Geotextile" : "Subgrade",
                  mm: area.geotextile ? 10 : 40, color: Theme.textFaint, hatch: area.geotextile)
        ]
    }

    var body: some View {
        GeometryReader { geo in
            let totalMM = layers.reduce(0) { $0 + $1.mm }
            let h = geo.size.height
            VStack(spacing: 2) {
                ForEach(Array(layers.enumerated()), id: \.offset) { idx, layer in
                    let frac = layer.mm / totalMM
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(layer.color.opacity(layer.hatch ? 0.4 : 0.92))
                        if layer.hatch {
                            HatchPattern().stroke(Theme.textMuted.opacity(0.5), lineWidth: 1)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        HStack {
                            Text(layer.name).font(.bl(11, .bold)).foregroundColor(.white)
                                .shadow(color: .black.opacity(0.3), radius: 1)
                            Spacer()
                            Text("\(Int(layer.mm)) mm").font(.bl(10, .semibold)).foregroundColor(.white.opacity(0.9))
                        }
                        .padding(.horizontal, 10)
                    }
                    .frame(height: max(18, (h - 8) * CGFloat(frac)))
                    .scaleEffect(x: animated ? (grow ? 1 : 0.2) : 1, anchor: .leading)
                    .opacity(animated ? (grow ? 1 : 0) : 1)
                    .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(Double(idx) * 0.08), value: grow)
                }
            }
        }
        .onAppear { if animated { grow = true } }
        .onDisappear { grow = false }
    }
}

struct HatchPattern: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let step: CGFloat = 8
        var x: CGFloat = -rect.height
        while x < rect.width {
            p.move(to: CGPoint(x: x, y: 0))
            p.addLine(to: CGPoint(x: x + rect.height, y: rect.height))
            x += step
        }
        return p
    }
}

// MARK: - Slope / water arrow

struct SlopeArrowView: View {
    var fallPerMetre: Double
    var animate: Bool = true
    @State private var drift = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack(alignment: .topLeading) {
                // sloped ground line
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h * 0.3))
                    p.addLine(to: CGPoint(x: w, y: h * 0.75))
                }
                .stroke(Theme.stone, style: StrokeStyle(lineWidth: 5, lineCap: .round))

                // direction arrow
                Path { p in
                    p.move(to: CGPoint(x: w * 0.2, y: h * 0.34))
                    p.addLine(to: CGPoint(x: w * 0.8, y: h * 0.72))
                }
                .stroke(Theme.water, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [7, 6]))

                Image(systemName: "arrow.down.right")
                    .font(.bl(20, .bold)).foregroundColor(Theme.water)
                    .position(x: w * 0.82, y: h * 0.72)

                // running droplets
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: "drop.fill")
                        .font(.bl(11)).foregroundColor(Theme.water)
                        .position(x: drift ? w * 0.85 : w * 0.15,
                                  y: drift ? h * 0.73 : h * 0.32)
                        .opacity(drift ? 0 : 1)
                        .animation(.easeIn(duration: 1.4).repeatForever(autoreverses: false)
                                    .delay(Double(i) * 0.45), value: drift)
                }

                Text("\(Int(fallPerMetre)) mm/m")
                    .font(.bl(11, .bold)).foregroundColor(Theme.water)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Capsule().fill(Theme.water.opacity(0.15)))
                    .position(x: w * 0.5, y: h * 0.18)
            }
        }
        .onAppear { if animate { drift = true } }
        .onDisappear { drift = false }
    }
}

// MARK: - Readiness ring

struct ReadinessRing: View {
    var progress: Double          // 0...1
    var size: CGFloat = 84
    var lineWidth: CGFloat = 9

    var body: some View {
        ZStack {
            Circle().stroke(Theme.border, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(ringColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)
            VStack(spacing: 0) {
                Text("\(Int(progress * 100))").font(.bl(size * 0.26, .heavy)).foregroundColor(Theme.textTitle)
                Text("ready").font(.bl(size * 0.12, .semibold)).foregroundColor(Theme.textMuted)
            }
        }
        .frame(width: size, height: size)
    }

    private var ringColor: Color {
        progress >= 0.85 ? Theme.ok : (progress >= 0.45 ? Theme.secondary : Theme.action)
    }
}

// MARK: - Edge restraint frame (decorative)

struct EdgeFrameView: View {
    var on: Bool
    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .stroke(on ? Theme.restraint : Theme.border,
                    style: StrokeStyle(lineWidth: on ? 5 : 2, dash: on ? [] : [6, 5]))
    }
}

// MARK: - Signature canvas

struct SignatureCanvas: View {
    @Binding var pngData: Data?
    @State private var lines: [[CGPoint]] = []
    @State private var current: [CGPoint] = []
    @State private var canvasSize: CGSize = .zero

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(Theme.bgSecondary)
                    RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1)
                    SignaturePath(lines: lines, current: current)
                        .stroke(Theme.textTitle, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    if lines.isEmpty && current.isEmpty {
                        Text("Sign here").font(.blCallout).foregroundColor(Theme.textFaint)
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in current.append(v.location); canvasSize = geo.size }
                        .onEnded { _ in lines.append(current); current = []; export(geo.size) }
                )
            }
            .frame(height: 150)

            HStack {
                GhostButton(title: "Clear Signature", icon: "xmark", color: Theme.defect) {
                    lines = []; current = []; pngData = nil
                }
            }
        }
    }

    private func export(_ size: CGSize) {
        guard size.width > 0 else { return }
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            UIColor(hexString: "#102A4A").setStroke()
            let path = UIBezierPath()
            path.lineWidth = 2.5; path.lineCapStyle = .round; path.lineJoinStyle = .round
            for line in lines {
                guard let first = line.first else { continue }
                path.move(to: first)
                for pt in line.dropFirst() { path.addLine(to: pt) }
            }
            path.stroke()
        }
        pngData = img.pngData()
    }
}

struct SignaturePath: Shape {
    var lines: [[CGPoint]]
    var current: [CGPoint]
    func path(in rect: CGRect) -> Path {
        var p = Path()
        for line in lines + [current] {
            guard let first = line.first else { continue }
            p.move(to: first)
            for pt in line.dropFirst() { p.addLine(to: pt) }
        }
        return p
    }
}

// MARK: - Photo thumbnail / placeholder

struct PhotoThumb: View {
    var data: Data?
    var size: CGFloat = 64
    var corner: CGFloat = 12
    var body: some View {
        Group {
            if let data = data, let ui = UIImage(data: data) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                ZStack {
                    Rectangle().fill(Theme.bgSecondary)
                    Image(systemName: "photo").font(.bl(size * 0.32)).foregroundColor(Theme.textFaint)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: corner))
        .overlay(RoundedRectangle(cornerRadius: corner).stroke(Theme.border, lineWidth: 1))
    }
}
