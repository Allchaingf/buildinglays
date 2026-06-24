//
//  Models.swift
//  BuildingLays
//
//  All data structures for the paving planner. Everything is Codable and stored
//  locally as JSON (no account, no network).
//

import SwiftUI

// MARK: - Enums

enum UseType: String, Codable, CaseIterable, Identifiable {
    case path = "Path"
    case patio = "Patio"
    case driveway = "Driveway"
    var id: String { rawValue }

    /// Recommended dig depth (mm) for the build-up under this use.
    var defaultDigDepth: Double {
        switch self { case .path: return 150; case .patio: return 180; case .driveway: return 250 }
    }
    /// Recommended compacted sub-base thickness (mm).
    var defaultSubBase: Double {
        switch self { case .path: return 80; case .patio: return 100; case .driveway: return 150 }
    }
    var icon: String {
        switch self {
        case .path: return "arrow.up.and.down"
        case .patio: return "square.grid.2x2.fill"
        case .driveway: return "car.fill"
        }
    }
    var blurb: String {
        switch self {
        case .path: return "Light foot traffic — thinner build-up."
        case .patio: return "Seating & furniture — medium build-up."
        case .driveway: return "Vehicle load — deep build-up."
        }
    }
}

enum AreaShape: String, Codable, CaseIterable, Identifiable {
    case rectangle = "Rectangle"
    case lShape = "L-Shape"
    case custom = "Custom"
    var id: String { rawValue }
    /// Multiplier applied to length×width to approximate the true paved area.
    var areaFactor: Double {
        switch self { case .rectangle: return 1.0; case .lShape: return 0.75; case .custom: return 0.85 }
    }
}

enum PaverSize: String, Codable, CaseIterable, Identifiable {
    case brick = "200×100"
    case square300 = "300×300"
    case slab400 = "400×400"
    case slab450 = "450×450"
    case plank = "600×300"
    var id: String { rawValue }
    /// (length mm, width mm)
    var mm: (Double, Double) {
        switch self {
        case .brick: return (200, 100)
        case .square300: return (300, 300)
        case .slab400: return (400, 400)
        case .slab450: return (450, 450)
        case .plank: return (600, 300)
        }
    }
    /// Single paver footprint in m².
    var areaM2: Double { (mm.0 / 1000.0) * (mm.1 / 1000.0) }
}

enum PatternType: String, Codable, CaseIterable, Identifiable {
    case herringbone = "Herringbone"
    case stretcher = "Stretcher"
    case basketweave = "Basketweave"
    var id: String { rawValue }
    /// Extra material allowance for the laying pattern (proportion).
    var patternWaste: Double {
        switch self { case .herringbone: return 0.12; case .stretcher: return 0.05; case .basketweave: return 0.08 }
    }
    var note: String {
        switch self {
        case .herringbone: return "Strongest interlock — most edge cuts."
        case .stretcher: return "Simple running bond — least waste."
        case .basketweave: return "Decorative — moderate cuts."
        }
    }
}

enum Priority: String, Codable, CaseIterable, Identifiable {
    case low = "Low", medium = "Medium", high = "High"
    var id: String { rawValue }
    var color: Color {
        switch self { case .low: return Theme.ok; case .medium: return Theme.secondary; case .high: return Theme.defect }
    }
}

enum AreaStatus: String, Codable, CaseIterable, Identifiable {
    case planning = "Planning"
    case inProgress = "In Progress"
    case done = "Accepted"
    case defect = "Defect"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .planning: return Theme.textFaint
        case .inProgress: return Theme.working
        case .done: return Theme.ok
        case .defect: return Theme.defect
        }
    }
    var label: String { rawValue }
}

// MARK: - Sub-records

struct PhotoMarkup: Identifiable, Codable, Equatable {
    var id = UUID()
    var markType: String = "Slope"        // Slope / House Wall / Drain / Existing
    var severity: Int = 2                  // 1...5
    var caption: String = ""
    var imageData: Data? = nil
    var date: Date = Date()
    static let markTypes = ["Slope", "House Wall", "Drain", "Existing"]
}

struct DefectNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var issueType: String = "Settlement"   // Settlement / Ponding / Rocking paver / Weeds
    var severity: Int = 3                   // 1...5
    var fixAction: String = ""
    var caption: String = ""
    var imageData: Data? = nil
    var date: Date = Date()
    static let issueTypes = ["Settlement", "Ponding", "Rocking paver", "Weeds in joints"]
}

struct BuildStep: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var done: Bool = false
}

struct Signoff: Codable, Equatable {
    var reviewer: String = ""
    var decision: String = "Pending"        // Approved / Rejected / Conditional / Pending
    var comment: String = ""
    var signature: Data? = nil               // PNG of the drawn signature
    var date: Date? = nil
    static let decisions = ["Approved", "Conditional", "Rejected"]
}

// MARK: - Area (the paving project)

struct Area: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String = "New Area"
    var createdDate: Date = Date()

    // 01 Dimensions
    var length: Double = 5
    var width: Double = 4
    var useType: UseType = .patio
    var shape: AreaShape = .rectangle
    var tolerance: Double = 5               // %

    // 02 Photo markup
    var markups: [PhotoMarkup] = []

    // 03 Paver & pattern
    var paverSize: PaverSize = .brick
    var pattern: PatternType = .herringbone
    var cutPercent: Double = 8              // user cut allowance %
    var orientation: Double = 45            // degrees

    // 04 Excavation & sub-base
    var digDepth: Double = 180
    var subBaseThickness: Double = 100
    var heavyLoad: Bool = false
    var geotextile: Bool = true

    // 05 Bedding
    var beddingType: String = "Sharp Sand"  // Sharp Sand / Grit / Mortar
    var bedThickness: Double = 40
    var screed: Bool = true

    // 06 Falls & drainage
    var fallDirection: String = "Away from house"
    var fallPerMetre: Double = 15            // mm per metre
    var channelDrain: Bool = false
    var soakaway: Bool = false

    // 08 Edge restraints
    var edgeType: String = "Concrete Haunch"   // Concrete Haunch / Plastic / Kerb
    var haunching: Bool = true
    var kerb: Bool = false

    // 09 Compaction
    var layerLifts: Double = 75              // mm per lift
    var plateCompactor: Bool = true
    var settlePavers: Bool = false
    var compactionChecked: Bool = false

    // 10 Cuts & borders
    var borderType: String = "Soldier Course" // Soldier Course / Stretcher / None
    var borderWidth: Double = 200            // mm
    var cutPavers: Int = 0                   // computed, stored

    // 11 Joint & finish
    var jointFill: String = "Kiln Sand"      // Kiln Sand / Polymeric / Mortar
    var sweepVibrate: Bool = true
    var sealing: Bool = false
    var cureDays: Double = 2

    // 13 Cost (per-unit, user editable)
    var paverUnitCost: Double = 0.85
    var subBaseTonneCost: Double = 38
    var sandTonneCost: Double = 45
    var edgeMetreCost: Double = 12
    var drainageCost: Double = 0

    // 15 Build sequence
    var steps: [BuildStep] = Area.defaultSteps()

    // 16 Defects
    var defects: [DefectNote] = []

    // 17 Status
    var status: AreaStatus = .planning
    var priority: Priority = .medium
    var notes: String = ""

    // Cover photo
    var coverImage: Data? = nil

    // 18 Signoff
    var signoff: Signoff = Signoff()

    static func defaultSteps() -> [BuildStep] {
        ["Excavate", "Lay sub-base", "Compact base", "Lay bedding", "Lay pavers", "Compact pavers", "Joint & finish"]
            .map { BuildStep(name: $0) }
    }
}

// MARK: - Reminder

enum ReminderType: String, Codable, CaseIterable, Identifiable {
    case compact = "Compact base in layers"
    case checkFalls = "Check falls & puddles after rain"
    case topUpSand = "Top up joint sand"
    case inspect = "Inspect paving"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .compact: return "square.stack.3d.up.fill"
        case .checkFalls: return "drop.fill"
        case .topUpSand: return "hourglass"
        case .inspect: return "magnifyingglass"
        }
    }
}

struct Reminder: Identifiable, Codable, Equatable {
    var id = UUID()
    var type: ReminderType = .compact
    var date: Date = Date().addingTimeInterval(86400)
    var areaTitle: String = ""
    var notifID: String = UUID().uuidString
    var repeatsWeekly: Bool = false
}

// MARK: - Settings enums

enum UnitSystem: String, Codable, CaseIterable, Identifiable {
    case metric = "Metric"
    case imperial = "Imperial"
    var id: String { rawValue }
    var lengthUnit: String { self == .metric ? "m" : "ft" }
    var areaUnit: String { self == .metric ? "m²" : "ft²" }
    var smallUnit: String { self == .metric ? "mm" : "in" }
    var massUnit: String { self == .metric ? "t" : "ton" }
}

enum ThemeMode: String, Codable, CaseIterable, Identifiable {
    case system = "System", light = "Light", dark = "Dark"
    var id: String { rawValue }
    var scheme: ColorScheme? {
        switch self { case .system: return nil; case .light: return .light; case .dark: return .dark }
    }
    var icon: String {
        switch self { case .system: return "circle.lefthalf.fill"; case .light: return "sun.max.fill"; case .dark: return "moon.fill" }
    }
}
