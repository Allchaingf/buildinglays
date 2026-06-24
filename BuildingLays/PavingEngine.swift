//
//  PavingEngine.swift
//  BuildingLays
//
//  The "paving pie" engine — turns an Area's inputs into pavers, cuts, tonnage,
//  volumes, falls and costs. This is the heart of the app: not "area × piece",
//  but the full build-up from dig to joints.
//

import Foundation

/// Material densities (tonnes per m³) used to convert volume → tonnage.
private enum Density {
    static let subBase = 2.0    // MOT Type 1 (compacted)
    static let sand    = 1.6    // sharp / grit sand
    static let mortar  = 2.1
}

struct PavingResult {
    var areaM2: Double = 0
    var perimeterM: Double = 0

    var paverCount: Int = 0
    var paverWaste: Int = 0          // extra units for cuts/breakage
    var paverTotal: Int = 0          // count + waste
    var cutPavers: Int = 0

    var excavationM3: Double = 0
    var subBaseM3: Double = 0
    var subBaseTonnes: Double = 0
    var beddingM3: Double = 0
    var beddingTonnes: Double = 0
    var jointSandTonnes: Double = 0
    var geotextileM2: Double = 0

    var totalFallDrop: Double = 0    // mm across the longest run
    var fallOK: Bool = true

    var edgeMetres: Double = 0

    // Costs
    var paverCost: Double = 0
    var subBaseCost: Double = 0
    var sandCost: Double = 0
    var edgeCost: Double = 0
    var drainageCost: Double = 0
    var subtotal: Double = 0
    var contingency: Double = 0
    var grandTotal: Double = 0

    /// 0...1 readiness across the key spec areas.
    var readiness: Double = 0
}

enum PavingEngine {

    static func compute(_ a: Area) -> PavingResult {
        var r = PavingResult()

        // --- Area & perimeter ---
        let rawArea = max(a.length, 0) * max(a.width, 0)
        r.areaM2 = rawArea * a.shape.areaFactor
        r.perimeterM = 2 * (max(a.length, 0) + max(a.width, 0)) * (a.shape == .rectangle ? 1 : 1.15)

        // --- Pavers ---
        let unit = a.paverSize.areaM2
        let baseCount = unit > 0 ? r.areaM2 / unit : 0
        r.paverCount = Int(ceil(baseCount))

        // waste = pattern factor + user cut allowance + tolerance buffer
        let wasteFactor = a.pattern.patternWaste + (a.cutPercent / 100.0) + (a.tolerance / 100.0)
        r.paverWaste = Int(ceil(baseCount * wasteFactor))
        r.paverTotal = r.paverCount + r.paverWaste

        // cut pavers ≈ around the perimeter; herringbone needs more
        let avgPaverEdge = (a.paverSize.mm.0 + a.paverSize.mm.1) / 2000.0 // m
        let perimeterRun = r.perimeterM
        let cutDensity = a.pattern == .herringbone ? 1.8 : (a.pattern == .basketweave ? 1.2 : 0.9)
        r.cutPavers = avgPaverEdge > 0 ? Int(ceil(perimeterRun / avgPaverEdge * 0.5 * cutDensity)) : 0

        // --- Excavation & layers (mm → m) ---
        let dig = a.digDepth / 1000.0
        let sub = a.subBaseThickness / 1000.0
        let bed = a.bedThickness / 1000.0

        r.excavationM3 = r.areaM2 * dig
        r.subBaseM3 = r.areaM2 * sub
        r.subBaseTonnes = r.subBaseM3 * Density.subBase

        r.beddingM3 = r.areaM2 * bed
        let bedDensity = a.beddingType == "Mortar" ? Density.mortar : Density.sand
        r.beddingTonnes = r.beddingM3 * bedDensity

        // joint sand: thin film across joints — approx 0.0008 m³ per m² for brick pavers,
        // scaled by paver size (smaller pavers = more joints).
        let jointFactor = a.paverSize == .brick ? 1.4 : (a.paverSize == .plank ? 1.1 : 0.8)
        let jointM3 = r.areaM2 * 0.0008 * jointFactor
        r.jointSandTonnes = jointM3 * Density.sand

        r.geotextileM2 = a.geotextile ? r.areaM2 * 1.1 : 0

        // --- Falls ---
        r.totalFallDrop = a.fallPerMetre * max(a.length, a.width)
        // Good practice: 1:80 (12.5 mm/m) for paving, minimum ~10 mm/m.
        r.fallOK = a.fallPerMetre >= 10

        // --- Edges ---
        r.edgeMetres = r.perimeterM

        // --- Costs ---
        r.paverCost   = Double(r.paverTotal) * a.paverUnitCost
        r.subBaseCost = r.subBaseTonnes * a.subBaseTonneCost
        r.sandCost    = (r.beddingTonnes + r.jointSandTonnes) * a.sandTonneCost
        r.edgeCost    = r.edgeMetres * a.edgeMetreCost
        r.drainageCost = a.drainageCost + (a.channelDrain ? r.perimeterM * 22 : 0) + (a.soakaway ? 180 : 0)
        r.subtotal = r.paverCost + r.subBaseCost + r.sandCost + r.edgeCost + r.drainageCost
        r.contingency = r.subtotal * 0.10
        r.grandTotal = r.subtotal + r.contingency

        // --- Readiness ---
        r.readiness = readiness(a)
        return r
    }

    /// How complete the plan is, across the spec's key stages.
    static func readiness(_ a: Area) -> Double {
        var done = 0.0
        let total = 8.0
        if a.length > 0 && a.width > 0 { done += 1 }                 // dimensions
        if a.subBaseThickness > 0 && a.digDepth > 0 { done += 1 }    // sub-base
        if a.bedThickness > 0 { done += 1 }                          // bedding
        if a.fallPerMetre >= 10 { done += 1 }                        // falls
        if a.haunching || a.kerb || a.edgeType != "" { done += 1 }   // edges
        if a.compactionChecked { done += 1 }                         // compaction
        if a.sweepVibrate { done += 1 }                              // joints
        if a.steps.allSatisfy({ $0.done }) { done += 1 }             // sequence
        return done / total
    }

    /// Leak-of-water-style hint: where the slope sends the water.
    static func drainageSummary(_ a: Area) -> String {
        var dest = a.fallDirection
        if a.channelDrain { dest += " → channel drain" }
        else if a.soakaway { dest += " → soakaway" }
        else { dest += " → ground" }
        return dest
    }
}

// MARK: - Number formatting helpers

extension Double {
    func fmt(_ digits: Int = 1) -> String {
        if self == rounded() && digits == 0 { return String(Int(self)) }
        return String(format: "%.\(digits)f", self)
    }
    func tonnes() -> String { fmt(2) + " t" }
    func m2() -> String { fmt(1) + " m²" }
    func m3() -> String { fmt(2) + " m³" }
}
