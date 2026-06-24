//
//  BuildScreens.swift
//  BuildingLays
//
//  The Pattern, Sub-base and Falls tabs. Each binds to the currently-selected
//  area through ActiveAreaScaffold, recomputes the paving engine live, and writes
//  every control straight back into the model.
//
//  Screens: Paver & Pattern (03), Excavation & Sub-base (04), Bedding Layer (05),
//  Falls & Drainage (06). Controls are grouped to stay within the ViewBuilder
//  10-child limit.
//

import SwiftUI

// MARK: - Pattern tab · Paver & Pattern (03)

struct PatternTabView: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @State private var toast: String?
    @State private var reveal: Double = 1

    var body: some View {
        ActiveAreaScaffold(tabTitle: "Pattern") { area, result in
            VStack(alignment: .leading, spacing: 16) {
                ScreenTitleBar(title: "Paver & Pattern", subtitle: "Set paver size and laying pattern.",
                               icon: "square.grid.3x3.fill", hot: true)

                BLCard {
                    ZStack {
                        PaverFieldView(pattern: area.wrappedValue.pattern, cell: 15,
                                       reveal: reveal, showCuts: true)
                            .frame(height: 190).clipShape(RoundedRectangle(cornerRadius: 12))
                        VStack { Spacer()
                            Text(area.wrappedValue.pattern.note).font(.blCaption).foregroundColor(.white)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Capsule().fill(Color.black.opacity(0.45)))
                                .padding(.bottom, 8)
                        }
                    }
                }

                Group {
                    Text("Pattern").font(.blCaption).foregroundColor(Theme.textMuted)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(PatternType.allCases) { p in
                                PatternThumb(pattern: p, selected: area.wrappedValue.pattern == p) {
                                    area.wrappedValue.pattern = p
                                    reveal = 0
                                    withAnimation(.easeOut(duration: 0.7)) { reveal = 1 }
                                }
                            }
                        }.padding(.vertical, 2)
                    }
                    EnumChips(title: "Paver Size", selection: area.paverSize, accent: Theme.secondary)
                    BLSlider(title: "Cut allowance", value: area.cutPercent, range: 0...20, step: 1,
                             unit: "%", accent: Theme.action)
                    BLSlider(title: "Orientation", value: area.orientation, range: 0...90, step: 5,
                             unit: "°", accent: Theme.primary)
                    HStack(spacing: 10) {
                        StatChip(value: "\(result.paverTotal)", label: "Pavers (incl. waste)", color: Theme.stoneDeep, icon: "square.grid.3x3.fill")
                        StatChip(value: "\(result.cutPavers)", label: "Cut pavers", color: Theme.action, icon: "scissors")
                    }
                }

                VStack(spacing: 10) {
                    ActionButton(title: "Apply Pattern", icon: "checkmark.circle.fill") {
                        vm.updateArea(area.wrappedValue); Haptics.success(); toast = "Pattern applied"
                    }
                    HStack(spacing: 10) {
                        SecondaryButton(title: "Keep Pattern", icon: "tray.and.arrow.down.fill") {
                            vm.updateArea(area.wrappedValue); toast = "Pattern kept"
                        }
                        GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                            area.wrappedValue.cutPercent = 8; area.wrappedValue.orientation = 45; toast = "Fields cleared"
                        }
                    }
                    ActionButton(title: "Open Excavation & Sub-base", icon: "square.stack.3d.up.fill") {
                        nav.go(.subbase)
                    }
                }
            }
        }
        .toast($toast)
    }
}

struct PatternThumb: View {
    let pattern: PatternType
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            VStack(spacing: 6) {
                PaverFieldView(pattern: pattern, cell: 7, reveal: 1)
                    .frame(width: 96, height: 70).clipShape(RoundedRectangle(cornerRadius: 10))
                Text(pattern.rawValue).font(.bl(12, selected ? .bold : .medium))
                    .foregroundColor(selected ? Theme.action : Theme.textMuted)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 14)
                        .stroke(selected ? Theme.action : Theme.border, lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Sub-base tab · Excavation & Sub-base (04) + Bedding Layer (05)

struct SubBaseTabView: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @State private var toast: String?
    private let beddingTypes = ["Sharp Sand", "Grit", "Mortar"]

    var body: some View {
        ActiveAreaScaffold(tabTitle: "Sub-base") { area, result in
            VStack(alignment: .leading, spacing: 16) {
                ScreenTitleBar(title: "Excavation & Sub-base", subtitle: "Dig depth and base for the load.",
                               icon: "square.stack.3d.up.fill", hot: true)

                BLCard {
                    HStack(spacing: 16) {
                        CrossSectionView(area: area.wrappedValue).frame(width: 110, height: 160)
                        VStack(alignment: .leading, spacing: 8) {
                            DetailStat(label: "Excavation", value: result.excavationM3.m3(), icon: "scissors")
                            DetailStat(label: "Sub-base", value: vm.mass(result.subBaseTonnes), icon: "square.stack.3d.up.fill")
                            DetailStat(label: "Bedding", value: vm.mass(result.beddingTonnes), icon: "ruler.fill")
                            DetailStat(label: "Geotextile", value: area.wrappedValue.geotextile ? result.geotextileM2.m2() : "—", icon: "rectangle.stack.fill")
                        }
                        Spacer()
                    }
                }

                Group {
                    BLSlider(title: "Dig depth", value: area.digDepth, range: 100...350, step: 10, unit: "mm", accent: Theme.primary)
                    BLSlider(title: "Sub-base thickness", value: area.subBaseThickness, range: 50...250, step: 10, unit: "mm", accent: Theme.primary)
                    BLToggle(title: "Heavy / vehicle load", subtitle: "Thicker base for driveways & parking",
                             icon: "car.fill", isOn: area.heavyLoad)
                    BLToggle(title: "Geotextile membrane", subtitle: "Stops the base silting into the subgrade",
                             icon: "rectangle.stack.fill", isOn: area.geotextile)
                    ActionButton(title: "Set Sub-base", icon: "checkmark.circle.fill") {
                        if area.wrappedValue.heavyLoad {
                            area.wrappedValue.subBaseThickness = max(area.wrappedValue.subBaseThickness, 150)
                        }
                        vm.updateArea(area.wrappedValue); Haptics.success(); toast = "Sub-base set"
                    }
                }

                Divider().background(Theme.divider)

                Group {
                    SectionHeader(title: "Bedding Layer", subtitle: "Levelling course under the pavers", icon: "ruler.fill")
                    ChipPicker(title: "Bedding Type", options: beddingTypes, selection: area.beddingType, accent: Theme.secondary)
                    BLSlider(title: "Bed thickness", value: area.bedThickness, range: 20...60, step: 5, unit: "mm", accent: Theme.secondary)
                    BLToggle(title: "Screed rails", subtitle: "Use rails for a flat, even bed",
                             icon: "ruler.fill", isOn: area.screed)
                    ResultBanner(title: "Bedding volume", value: result.beddingM3.m3(), color: Theme.secondary, icon: "cube.fill")
                }

                VStack(spacing: 10) {
                    ActionButton(title: "Set Bedding", icon: "checkmark.circle.fill") {
                        vm.updateArea(area.wrappedValue); Haptics.success(); toast = "Bedding set"
                    }
                    HStack(spacing: 10) {
                        SecondaryButton(title: "Keep", icon: "tray.and.arrow.down.fill") {
                            vm.updateArea(area.wrappedValue); toast = "Kept"
                        }
                        GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                            area.wrappedValue.digDepth = area.wrappedValue.useType.defaultDigDepth
                            area.wrappedValue.subBaseThickness = area.wrappedValue.useType.defaultSubBase
                            area.wrappedValue.bedThickness = 40
                            toast = "Reset to defaults"
                        }
                    }
                    ActionButton(title: "Open Falls & Drainage", icon: "drop.fill") { nav.go(.falls) }
                }
            }
        }
        .toast($toast)
    }
}

// MARK: - Falls tab · Falls & Drainage (06)

struct FallsTabView: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @State private var toast: String?
    private let directions = ["Away from house", "To channel", "To garden", "To road"]

    var body: some View {
        ActiveAreaScaffold(tabTitle: "Falls") { area, result in
            VStack(alignment: .leading, spacing: 16) {
                ScreenTitleBar(title: "Falls & Drainage", subtitle: "Slope away from buildings, drain the water.",
                               icon: "drop.fill", hot: true)

                BLCard {
                    SlopeArrowView(fallPerMetre: area.wrappedValue.fallPerMetre)
                        .frame(height: 160)
                }

                Group {
                    ChipPicker(title: "Fall Direction", options: directions, selection: area.fallDirection, accent: Theme.water)
                    BLSlider(title: "Fall per metre", value: area.fallPerMetre, range: 0...30, step: 1, unit: "mm/m", accent: Theme.water)
                    BLToggle(title: "Channel drain", subtitle: "Linear drain along a low edge",
                             icon: "arrow.down.right", isOn: area.channelDrain)
                    BLToggle(title: "Soakaway", subtitle: "Collect & disperse runoff below ground",
                             icon: "arrow.down.circle.fill", isOn: area.soakaway)
                    ResultBanner(title: result.fallOK ? "Good fall — water will run off" : "Fall too shallow — risk of puddles",
                                 value: "Drop \(Int(result.totalFallDrop)) mm • \(PavingEngine.drainageSummary(area.wrappedValue))",
                                 color: result.fallOK ? Theme.ok : Theme.warn,
                                 icon: result.fallOK ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                }

                VStack(spacing: 10) {
                    ActionButton(title: "Set Falls", icon: "checkmark.circle.fill") {
                        vm.updateArea(area.wrappedValue)
                        if result.fallOK { Haptics.success(); toast = "Falls set" }
                        else { Haptics.warning(); toast = "Saved — but increase the fall" }
                    }
                    HStack(spacing: 10) {
                        SecondaryButton(title: "Keep Falls", icon: "tray.and.arrow.down.fill") {
                            vm.updateArea(area.wrappedValue); toast = "Falls kept"
                        }
                        GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                            area.wrappedValue.fallPerMetre = 15; area.wrappedValue.channelDrain = false
                            area.wrappedValue.soakaway = false; toast = "Fields cleared"
                        }
                    }
                    ActionButton(title: "Open Quantity & Tonnage", icon: "doc.text.fill") { nav.go(.reports) }
                }
            }
        }
        .toast($toast)
    }
}
