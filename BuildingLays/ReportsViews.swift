//
//  ReportsViews.swift
//  BuildingLays
//
//  The "Reports" tab: Quantity & Tonnage (07), Material List (12),
//  Cost Estimate (13), Joint & Finish (11) and Reminders & Reports (19).
//  Real local notifications and a real PDF export of the chosen sections.
//

import SwiftUI

// MARK: - Reports tab root

struct ReportsTabView: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator

    var body: some View {
        NavigationView {
            ZStack {
                Theme.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        if vm.areas.isEmpty {
                            EmptyAreaState()
                                .padding(.top, 30)
                        } else if let id = vm.selectedAreaID ?? vm.areas.first?.id,
                                  let b = vm.binding(for: id) {
                            AreaPickerBar()
                            QuantityTonnageCard(area: b)
                            buildLinks(b)
                        }
                        RemindersReportsSection(areaID: vm.selectedAreaID ?? vm.areas.first?.id)
                    }
                    .padding(18).padding(.bottom, 36)
                }
            }
            .navigationBarTitle("Reports", displayMode: .inline)
            .navigationBarItems(trailing:
                NavigationLink(destination: SettingsView()) {
                    Image(systemName: "gearshape.fill").font(.bl(17, .semibold)).foregroundColor(Theme.primary)
                }
            )
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    @ViewBuilder
    private func buildLinks(_ b: Binding<Area>) -> some View {
        VStack(spacing: 12) {
            NavLinkButton(title: "Material List", icon: "shippingbox.fill", color: Theme.stoneDeep) {
                MaterialListScreen(area: b)
            }
            NavLinkButton(title: "Cost Estimate", icon: "creditcard.fill", color: Theme.primary) {
                CostEstimateScreen(area: b)
            }
            NavLinkButton(title: "Joint & Finish", icon: "paintbrush.fill", color: Theme.action) {
                JointFinishScreen(area: b)
            }
        }
    }
}

// MARK: - 07 Quantity & Tonnage

struct QuantityTonnageCard: View {
    @EnvironmentObject var vm: AppViewModel
    @Binding var area: Area
    @State private var toast: String?
    private let cols = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        let r = vm.result(for: area)
        return VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Quantity & Tonnage 🔥", subtitle: "Count pavers and tonnes of materials.",
                          icon: "number.circle.fill")
            LazyVGrid(columns: cols, spacing: 10) {
                StatChip(value: "\(r.paverTotal)", label: "Pavers incl. waste", color: Theme.stoneDeep, icon: "square.grid.3x3.fill")
                StatChip(value: "\(r.cutPavers)", label: "Cut pavers", color: Theme.action, icon: "scissors")
                StatChip(value: vm.mass(r.subBaseTonnes), label: "Sub-base", color: Theme.primary, icon: "square.stack.3d.up.fill")
                StatChip(value: vm.mass(r.beddingTonnes), label: "Bedding sand", color: Theme.secondary, icon: "ruler.fill")
                StatChip(value: vm.mass(r.jointSandTonnes), label: "Joint sand", color: Theme.water, icon: "drop.fill")
                StatChip(value: vm.len(r.edgeMetres), label: "Edge restraint", color: Theme.action, icon: "square.dashed")
            }
            ActionButton(title: "Calculate Quantities", icon: "number") {
                Haptics.success(); toast = "Quantities calculated"
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.border, lineWidth: 1))
        .shadow(color: Theme.shadow, radius: 10, y: 6)
        .toast($toast)
    }
}

// MARK: - 12 Material List

struct MaterialListScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @Binding var area: Area
    @State private var toast: String?

    var body: some View {
        let r = vm.result(for: area)
        return FunctionalScreen(title: "Material List", subtitle: "Full paving material list.",
                         icon: "shippingbox.fill") {
            BLCard {
                VStack(spacing: 0) {
                    MaterialRow(name: "Pavers (\(area.paverSize.rawValue))", qty: "\(r.paverTotal) pcs", icon: "square.grid.3x3.fill", color: Theme.stoneDeep)
                    Divider().background(Theme.divider)
                    MaterialRow(name: "Sub-base (MOT Type 1)", qty: vm.mass(r.subBaseTonnes), icon: "square.stack.3d.up.fill", color: Theme.primary)
                    Divider().background(Theme.divider)
                    MaterialRow(name: "Bedding sand", qty: vm.mass(r.beddingTonnes), icon: "ruler.fill", color: Theme.secondary)
                    Divider().background(Theme.divider)
                    MaterialRow(name: "Joint sand (\(area.jointFill))", qty: vm.mass(r.jointSandTonnes), icon: "drop.fill", color: Theme.water)
                    Divider().background(Theme.divider)
                    MaterialRow(name: "Edge restraint (\(area.edgeType))", qty: vm.len(r.edgeMetres), icon: "square.dashed", color: Theme.action)
                    if area.geotextile {
                        Divider().background(Theme.divider)
                        MaterialRow(name: "Geotextile membrane", qty: r.geotextileM2.m2(), icon: "rectangle.stack.fill", color: Theme.textMuted)
                    }
                }
            }
            ResultBanner(title: "Includes pattern + cut + tolerance waste",
                         value: "\(area.pattern.rawValue) • \(Int(area.tolerance))% tolerance",
                         color: Theme.ok, icon: "checkmark.seal.fill")

            ActionButton(title: "Build List", icon: "checkmark.circle.fill") {
                Haptics.success(); toast = "Material list built"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep List", icon: "tray.and.arrow.down.fill") { toast = "List kept" }
                GhostButton(title: "Recalc", icon: "arrow.clockwise", color: Theme.primary) { toast = "Recalculated" }
            }
            NavLinkButton(title: "Open Cost Estimate", icon: "creditcard.fill") { CostEstimateScreen(area: $area) }
        }
        .toast($toast)
    }
}

struct MaterialRow: View {
    let name: String, qty: String, icon: String, color: Color
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9).fill(color.opacity(0.15)).frame(width: 34, height: 34)
                Image(systemName: icon).font(.bl(15, .bold)).foregroundColor(color)
            }
            Text(name).font(.blCallout).foregroundColor(Theme.textBody)
            Spacer()
            Text(qty).font(.bl(14, .bold)).foregroundColor(Theme.textTitle)
        }
        .padding(.vertical, 10)
    }
}

// MARK: - 13 Cost Estimate

struct CostEstimateScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @Binding var area: Area
    @State private var toast: String?
    private let currencies = ["£", "$", "€", "₴", "zł"]

    var body: some View {
        let r = vm.result(for: area)
        return FunctionalScreen(title: "Cost Estimate", subtitle: "Add up pavers, sub-base and edges.",
                         icon: "creditcard.fill") {
            ChipPicker(title: "Currency", options: currencies, selection: $vm.currency, accent: Theme.primary)

            BLCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Unit rates", icon: "slider.horizontal.3")
                    BLNumberField(title: "Paver unit cost (\(vm.currency)/pc)", value: $area.paverUnitCost, icon: "square.grid.3x3.fill")
                    BLNumberField(title: "Sub-base (\(vm.currency)/t)", value: $area.subBaseTonneCost, icon: "square.stack.3d.up.fill")
                    BLNumberField(title: "Sand (\(vm.currency)/t)", value: $area.sandTonneCost, icon: "drop.fill")
                    BLNumberField(title: "Edge restraint (\(vm.currency)/m)", value: $area.edgeMetreCost, icon: "square.dashed")
                    BLNumberField(title: "Extra drainage (\(vm.currency))", value: $area.drainageCost, icon: "arrow.down.right")
                }
            }

            BLCard {
                let rows: [(String, String, Bool)] = [
                    ("Pavers", vm.money(r.paverCost), false),
                    ("Sub-base", vm.money(r.subBaseCost), false),
                    ("Sand", vm.money(r.sandCost), false),
                    ("Edges", vm.money(r.edgeCost), false),
                    ("Drainage", vm.money(r.drainageCost), false),
                    ("Contingency (10%)", vm.money(r.contingency), false),
                    ("TOTAL", vm.money(r.grandTotal), true)
                ]
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                        CostRow(name: row.0, value: row.1, bold: row.2)
                        if idx < rows.count - 1 { Divider().background(Theme.divider) }
                    }
                }
            }

            ActionButton(title: "Calculate Cost", icon: "checkmark.circle.fill") {
                vm.updateArea(area); Haptics.success(); toast = "Cost calculated"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep Estimate", icon: "tray.and.arrow.down.fill") {
                    vm.updateArea(area); toast = "Estimate kept"
                }
                GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                    area.paverUnitCost = 0.85; area.subBaseTonneCost = 38; area.sandTonneCost = 45
                    area.edgeMetreCost = 12; area.drainageCost = 0; toast = "Rates reset"
                }
            }
            NavLinkButton(title: "Open Layout Board", icon: "rectangle.grid.2x2.fill") { LayoutBoardScreen(area: $area) }
        }
        .toast($toast)
    }
}

struct CostRow: View {
    let name: String, value: String
    var bold: Bool = false
    var body: some View {
        HStack {
            Text(name).font(.bl(bold ? 16 : 14, bold ? .heavy : .medium))
                .foregroundColor(bold ? Theme.textTitle : Theme.textMuted)
            Spacer()
            Text(value).font(.bl(bold ? 18 : 14, bold ? .heavy : .bold))
                .foregroundColor(bold ? Theme.action : Theme.textTitle)
        }
        .padding(.vertical, 9)
    }
}

// MARK: - 11 Joint & Finish

struct JointFinishScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @Binding var area: Area
    @State private var toast: String?
    private let fills = ["Kiln Sand", "Polymeric", "Mortar"]

    var body: some View {
        FunctionalScreen(title: "Joint & Finish", subtitle: "Fill joints and finish the surface.",
                         icon: "paintbrush.fill") {
            BLCard {
                ZStack {
                    PaverFieldView(pattern: area.pattern, cell: 13, reveal: 1)
                        .frame(height: 150).clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            ChipPicker(title: "Joint Fill", options: fills, selection: $area.jointFill, accent: Theme.secondary)
            BLToggle(title: "Sweep & vibrate", subtitle: "Work the sand into the joints",
                     icon: "wind", isOn: $area.sweepVibrate)
            BLToggle(title: "Seal surface", subtitle: "Protect joints and reduce weeds",
                     icon: "drop.fill", isOn: $area.sealing)
            BLSlider(title: "Cure time", value: $area.cureDays, range: 0...7, step: 1, unit: "days", accent: Theme.primary)
            ResultBanner(title: "Finish",
                         value: "\(area.jointFill)\(area.sealing ? " + sealed" : "")",
                         color: Theme.ok, icon: "checkmark.seal.fill")

            ActionButton(title: "Set Finish", icon: "checkmark.circle.fill") {
                vm.updateArea(area); Haptics.success(); toast = "Finish set"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep", icon: "tray.and.arrow.down.fill") { vm.updateArea(area); toast = "Kept" }
                GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                    area.jointFill = "Kiln Sand"; area.sweepVibrate = true; area.sealing = false; area.cureDays = 2; toast = "Reset"
                }
            }
            NavLinkButton(title: "Open Material List", icon: "shippingbox.fill", color: Theme.stoneDeep) {
                MaterialListScreen(area: $area)
            }
        }
        .toast($toast)
    }
}

// MARK: - 19 Reminders & Reports

struct RemindersReportsSection: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var notifier = NotificationManager.shared
    let areaID: UUID?

    @State private var newType: ReminderType = .compact
    @State private var newDate = Date().addingTimeInterval(86400)
    @State private var repeats = false
    @State private var sections: Set<String> = ["Area", "Pie", "Tonnage", "Cost"]
    @State private var showShare = false
    @State private var pdfURL: URL?
    @State private var toast: String?

    private let allSections = ["Area", "Pie", "Tonnage", "Cost", "Defects"]

    private var activeArea: Area? {
        guard let id = areaID else { return vm.areas.first }
        return vm.areas.first { $0.id == id } ?? vm.areas.first
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Reminders & Reports", subtitle: "Set nudges and export a clean report.",
                          icon: "bell.fill")

            // Notifications permission
            BLCard {
                HStack(spacing: 12) {
                    Image(systemName: notifier.authorized ? "bell.badge.fill" : "bell.slash.fill")
                        .font(.bl(20, .bold)).foregroundColor(notifier.authorized ? Theme.ok : Theme.warn)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(notifier.authorized ? "Notifications on" : "Notifications off")
                            .font(.blCallout).foregroundColor(Theme.textTitle)
                        Text(notifier.authorized ? "Reminders will alert you on time." : "Enable to receive reminders.")
                            .font(.blCaption).foregroundColor(Theme.textMuted)
                    }
                    Spacer()
                    if !notifier.authorized {
                        PrimaryButton(title: "Enable", fullWidth: false) {
                            notifier.requestAuthorization { _ in }
                        }
                    }
                }
            }

            // Add reminder
            BLCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("New Reminder").font(.blHeadline).foregroundColor(Theme.textTitle)
                    EnumChips(title: "Reminder Type", selection: $newType, accent: Theme.action)
                    DatePicker("When", selection: $newDate, in: Date()...,
                               displayedComponents: [.date, .hourAndMinute])
                        .font(.blCallout).foregroundColor(Theme.textBody).accentColor(Theme.primary)
                    BLToggle(title: "Repeat weekly", icon: "arrow.clockwise", isOn: $repeats)
                    ActionButton(title: "Add Reminder", icon: "plus.circle.fill") { addReminder() }
                }
            }

            // Reminder list
            if !vm.reminders.isEmpty {
                ForEach(vm.reminders) { rem in
                    ReminderRow(reminder: rem) { vm.removeReminder(rem) }
                }
            }

            // Report builder
            BLCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Report").font(.blHeadline).foregroundColor(Theme.textTitle)
                    Text("Include Sections").font(.blCaption).foregroundColor(Theme.textMuted)
                    FlowChips(options: allSections, selected: $sections)
                    HStack {
                        Text("Format").font(.blCaption).foregroundColor(Theme.textMuted)
                        Spacer()
                        Text("PDF").font(.blCallout).foregroundColor(Theme.primary)
                    }
                    if activeArea == nil {
                        Text("Create an area to export a report.").font(.blCaption).foregroundColor(Theme.textFaint)
                    }
                    PrimaryButton(title: "Generate Report", icon: "doc.text.fill") {
                        if activeArea != nil { Haptics.tap(); toast = "Report ready — tap Export" }
                        else { Haptics.warning(); toast = "No area to report" }
                    }
                    ActionButton(title: "Export PDF", icon: "square.and.arrow.up") { exportPDF() }
                }
            }
        }
        .onAppear { notifier.refreshStatus() }
        .sheet(isPresented: $showShare) {
            if let url = pdfURL { ShareSheet(items: [url]) }
        }
        .toast($toast)
    }

    private func addReminder() {
        var rem = Reminder()
        rem.type = newType
        rem.date = newDate
        rem.repeatsWeekly = repeats
        rem.areaTitle = activeArea?.title ?? ""
        vm.addReminder(rem)
        Haptics.success(); toast = "Reminder scheduled"
    }

    private func exportPDF() {
        guard let area = activeArea else { Haptics.warning(); toast = "No area to export"; return }
        let r = vm.result(for: area)
        if let url = ReportBuilder.makePDF(area: area, result: r, vm: vm, sections: sections) {
            pdfURL = url
            Haptics.success()
            showShare = true
        } else {
            toast = "Could not build PDF"
        }
    }
}

struct ReminderRow: View {
    let reminder: Reminder
    let onDelete: () -> Void
    private static let df: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f
    }()
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(Theme.action.opacity(0.15)).frame(width: 38, height: 38)
                Image(systemName: reminder.type.icon).font(.bl(16, .bold)).foregroundColor(Theme.action)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(reminder.type.rawValue).font(.blCallout).foregroundColor(Theme.textTitle).lineLimit(1)
                Text("\(Self.df.string(from: reminder.date))\(reminder.repeatsWeekly ? " • weekly" : "")")
                    .font(.blCaption).foregroundColor(Theme.textMuted)
            }
            Spacer()
            Button(action: { Haptics.tap(); onDelete() }) {
                Image(systemName: "trash").font(.bl(15)).foregroundColor(Theme.defect)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
    }
}

/// Wrapping multi-select chips for report sections.
struct FlowChips: View {
    let options: [String]
    @Binding var selected: Set<String>
    private let cols = [GridItem(.adaptive(minimum: 92), spacing: 8)]
    var body: some View {
        LazyVGrid(columns: cols, spacing: 8) {
            ForEach(options, id: \.self) { opt in
                let on = selected.contains(opt)
                Text(opt)
                    .font(.bl(13, on ? .bold : .medium))
                    .foregroundColor(on ? .white : Theme.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 11).fill(on ? Theme.primary : Theme.bgSecondary))
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? Color.clear : Theme.border, lineWidth: 1))
                    .onTapGesture {
                        Haptics.tap()
                        if on { selected.remove(opt) } else { selected.insert(opt) }
                    }
            }
        }
    }
}
