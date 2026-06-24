//
//  AppViewModel.swift
//  BuildingLays
//
//  App-wide observable state: the area database, reminders, and user settings.
//  Injected as an @EnvironmentObject so every screen reads/writes the same source.
//

import SwiftUI
import Combine

final class AppViewModel: ObservableObject {

    // MARK: Data
    @Published var areas: [Area] = [] {
        didSet { PersistenceManager.shared.save(areas, to: "areas.json") }
    }
    @Published var reminders: [Reminder] = [] {
        didSet { PersistenceManager.shared.save(reminders, to: "reminders.json") }
    }

    /// The area currently being worked on in the Pattern / Sub-base / Falls tabs.
    @Published var selectedAreaID: UUID?

    // MARK: Settings (persisted to UserDefaults)
    @Published var units: UnitSystem {
        didSet { defaults.set(units.rawValue, forKey: K.units) }
    }
    @Published var currency: String {
        didSet { defaults.set(currency, forKey: K.currency) }
    }
    @Published var themeMode: ThemeMode {
        didSet { defaults.set(themeMode.rawValue, forKey: K.theme) }
    }
    @Published var defaultUse: UseType {
        didSet { defaults.set(defaultUse.rawValue, forKey: K.defaultUse) }
    }
    @Published var defaultPattern: PatternType {
        didSet { defaults.set(defaultPattern.rawValue, forKey: K.defaultPattern) }
    }
    @Published var hapticsOn: Bool {
        didSet { defaults.set(hapticsOn, forKey: K.haptics); Haptics.enabled = hapticsOn }
    }

    private let defaults = UserDefaults.standard
    private enum K {
        static let units = "bl_units", currency = "bl_currency", theme = "bl_theme"
        static let defaultUse = "bl_defaultUse", defaultPattern = "bl_defaultPattern", haptics = "bl_haptics"
    }

    // MARK: Init
    init() {
        units = UnitSystem(rawValue: defaults.string(forKey: K.units) ?? "") ?? .metric
        currency = defaults.string(forKey: K.currency) ?? "£"
        themeMode = ThemeMode(rawValue: defaults.string(forKey: K.theme) ?? "") ?? .system
        defaultUse = UseType(rawValue: defaults.string(forKey: K.defaultUse) ?? "") ?? .patio
        defaultPattern = PatternType(rawValue: defaults.string(forKey: K.defaultPattern) ?? "") ?? .herringbone
        hapticsOn = defaults.object(forKey: K.haptics) as? Bool ?? true
        Haptics.enabled = hapticsOn

        areas = PersistenceManager.shared.load([Area].self, from: "areas.json") ?? []
        reminders = PersistenceManager.shared.load([Reminder].self, from: "reminders.json") ?? []
        selectedAreaID = areas.first?.id
    }

    // MARK: Area CRUD
    func addArea(_ area: Area) {
        areas.insert(area, at: 0)
        selectedAreaID = area.id
    }

    func updateArea(_ area: Area) {
        guard let idx = areas.firstIndex(where: { $0.id == area.id }) else { return }
        areas[idx] = area
    }

    func deleteArea(_ area: Area) {
        areas.removeAll { $0.id == area.id }
        if selectedAreaID == area.id { selectedAreaID = areas.first?.id }
    }

    func duplicateArea(_ area: Area) {
        var copy = area
        copy.id = UUID()
        copy.title = area.title + " (copy)"
        copy.createdDate = Date()
        copy.signoff = Signoff()
        areas.insert(copy, at: 0)
        selectedAreaID = copy.id
    }

    /// Binding to an area by id (used by editor screens).
    func binding(for id: UUID) -> Binding<Area>? {
        guard let idx = areas.firstIndex(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { self.areas[idx] },
            set: { self.areas[idx] = $0 }
        )
    }

    var activeArea: Area? {
        guard let id = selectedAreaID else { return areas.first }
        return areas.first { $0.id == id } ?? areas.first
    }

    func result(for area: Area) -> PavingResult { PavingEngine.compute(area) }

    // MARK: Reminders
    func addReminder(_ reminder: Reminder) {
        reminders.insert(reminder, at: 0)
        NotificationManager.shared.schedule(reminder)
    }

    func removeReminder(_ reminder: Reminder) {
        NotificationManager.shared.cancel(reminder.notifID)
        reminders.removeAll { $0.id == reminder.id }
    }

    // MARK: Money formatting
    func money(_ value: Double) -> String {
        "\(currency)\(String(format: "%.0f", value.rounded()))"
    }

    // MARK: Unit-aware display (internal model is metric; these convert for display)
    /// Length value (stored as metres) → "x.x m" or "x.x ft".
    func len(_ metres: Double, _ digits: Int = 1) -> String {
        let v = units == .metric ? metres : metres * 3.28084
        return "\(v.fmt(digits)) \(units.lengthUnit)"
    }
    /// Area (stored as m²) → "x.x m²" or "x.x ft²".
    func areaStr(_ m2: Double) -> String {
        let v = units == .metric ? m2 : m2 * 10.7639
        return "\(v.fmt(1)) \(units.areaUnit)"
    }
    /// Mass (stored as tonnes) → "x.xx t" or "x.xx ton".
    func mass(_ tonnes: Double) -> String {
        let v = units == .metric ? tonnes : tonnes * 1.10231
        return "\(v.fmt(2)) \(units.massUnit)"
    }
    /// Small thickness (stored as mm) → "x mm" or "x.x in".
    func small(_ mm: Double) -> String {
        if units == .metric { return "\(Int(mm.rounded())) mm" }
        return "\((mm / 25.4).fmt(1)) in"
    }

    // MARK: Sample data
    func makeSampleArea() -> Area {
        var a = Area()
        a.title = "Back Yard Driveway"
        a.useType = .driveway
        a.length = 8
        a.width = 5
        a.shape = .rectangle
        a.paverSize = .brick
        a.pattern = .herringbone
        a.digDepth = 250
        a.subBaseThickness = 150
        a.bedThickness = 40
        a.fallPerMetre = 15
        a.fallDirection = "Away from house"
        a.channelDrain = true
        a.haunching = true
        a.edgeType = "Concrete Haunch"
        a.borderType = "Soldier Course"
        a.status = .inProgress
        a.priority = .high
        a.notes = "Herringbone with soldier border, channel drain along garage."
        a.markups = [
            PhotoMarkup(markType: "House Wall", severity: 3, caption: "Slope away from garage door."),
            PhotoMarkup(markType: "Drain", severity: 2, caption: "Existing gully at street edge.")
        ]
        a.steps = Area.defaultSteps()
        a.steps[0].done = true
        a.steps[1].done = true
        return a
    }

    var hasSeededSample: Bool {
        get { defaults.bool(forKey: "bl_seeded") }
        set { defaults.set(newValue, forKey: "bl_seeded") }
    }

    // MARK: Data export / wipe (local only)

    /// Writes the whole database to a temp JSON file and returns its URL for sharing.
    func exportDataURL() -> URL? {
        struct Backup: Encodable { let areas: [Area]; let reminders: [Reminder] }
        let backup = Backup(areas: areas, reminders: reminders)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(backup) else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("BuildingLays-Backup.json")
        do { try data.write(to: url, options: .atomic); return url }
        catch { return nil }
    }

    /// Removes every area + reminder and cancels all scheduled notifications.
    func clearAllData() {
        NotificationManager.shared.cancelAll()
        reminders = []
        areas = []
        selectedAreaID = nil
    }
}
