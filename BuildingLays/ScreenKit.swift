//
//  ScreenKit.swift
//  BuildingLays
//
//  Reusable scaffolding and form rows shared by all functional screens, plus the
//  active-area picker used by the Pattern / Sub-base / Falls / Reports tabs.
//

import SwiftUI

// MARK: - Screen header

struct ScreenTitleBar: View {
    let title: String
    var subtitle: String? = nil
    var icon: String = "square.grid.2x2.fill"
    var hot: Bool = false
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(hot ? Theme.actionGradient : Theme.primaryGradient)
                    .frame(width: 48, height: 48)
                    .shadow(color: hot ? Theme.orangeGlow : Theme.blueGlow, radius: 8, y: 4)
                Image(systemName: icon).font(.bl(20, .bold)).foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title).font(.bl(24, .heavy)).foregroundColor(Theme.textTitle)
                    if hot { Text("🔥").font(.bl(16)) }
                }
                if let subtitle = subtitle {
                    Text(subtitle).font(.blCaption).foregroundColor(Theme.textMuted)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Result banner (shows what the inputs produced)

struct ResultBanner: View {
    let title: String
    let value: String
    var color: Color = Theme.ok
    var icon: String = "checkmark.seal.fill"
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.bl(22, .bold)).foregroundColor(color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.blCaption).foregroundColor(Theme.textMuted)
                Text(value).font(.bl(18, .bold)).foregroundColor(Theme.textTitle)
            }
            Spacer()
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(color.opacity(0.12)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.25), lineWidth: 1))
    }
}

// MARK: - Form rows

struct BLToggle: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    @Binding var isOn: Bool
    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                Image(systemName: icon).font(.bl(16)).foregroundColor(Theme.primary).frame(width: 24)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.blCallout).foregroundColor(Theme.textBody)
                if let subtitle = subtitle {
                    Text(subtitle).font(.blCaption).foregroundColor(Theme.textMuted)
                }
            }
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden().toggleStyle(SwitchToggleStyle(tint: Theme.action))
        }
        .padding(.vertical, 4)
    }
}

struct BLSlider: View {
    let title: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 1
    var unit: String = ""
    var accent: Color = Theme.primary
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.blCaption).foregroundColor(Theme.textMuted)
                Spacer()
                Text("\(Int(value)) \(unit)").font(.blCallout).foregroundColor(accent)
            }
            Slider(value: $value, in: range, step: step).accentColor(accent)
        }
    }
}

/// Generic enum-style picker shown as a labelled chip row.
struct EnumChips<T: RawRepresentable & CaseIterable & Hashable>: View where T.RawValue == String {
    let title: String
    @Binding var selection: T
    var accent: Color = Theme.action
    var body: some View {
        let options = Array(T.allCases).map { $0.rawValue }
        ChipPicker(title: title, options: options,
                   selection: Binding(
                    get: { selection.rawValue },
                    set: { if let v = T(rawValue: $0) { selection = v } }),
                   accent: accent)
    }
}

// MARK: - Action bar (Set / Keep / Clear + Next)

struct ScreenActions: View {
    var setTitle: String
    var keepTitle: String
    var nextTitle: String
    var nextIcon: String = "arrow.right.circle.fill"
    var onSet: () -> Void
    var onKeep: () -> Void
    var onClear: () -> Void
    var onNext: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            ActionButton(title: setTitle, icon: "checkmark.circle.fill", action: onSet)
            HStack(spacing: 10) {
                SecondaryButton(title: keepTitle, icon: "tray.and.arrow.down.fill", action: onKeep)
                GhostButton(title: "Clear", icon: "xmark", color: Theme.defect, action: onClear)
            }
            PrimaryButton(title: nextTitle, icon: nextIcon, action: onNext)
        }
        .padding(.top, 4)
    }
}

// MARK: - Active area gate

/// Wraps a tab's content; shows a friendly empty state if there's no area yet,
/// otherwise an area picker plus the editor bound to the live area.
struct ActiveAreaScaffold<Content: View>: View {
    let tabTitle: String
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @ViewBuilder var content: (Binding<Area>, PavingResult) -> Content

    var body: some View {
        NavigationView {
            ZStack {
                Theme.bg.ignoresSafeArea()
                if vm.areas.isEmpty {
                    EmptyAreaState()
                } else if let id = vm.selectedAreaID ?? vm.areas.first?.id,
                          let binding = vm.binding(for: id) {
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 18) {
                            AreaPickerBar()
                            content(binding, vm.result(for: binding.wrappedValue))
                        }
                        .padding(18).padding(.bottom, 30)
                    }
                } else {
                    EmptyAreaState()
                }
            }
            .navigationBarTitle(tabTitle, displayMode: .inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

struct AreaPickerBar: View {
    @EnvironmentObject var vm: AppViewModel
    var body: some View {
        Menu {
            ForEach(vm.areas) { area in
                Button {
                    vm.selectedAreaID = area.id
                } label: {
                    Label(area.title, systemImage: vm.selectedAreaID == area.id ? "checkmark" : "circle")
                }
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "square.grid.2x2.fill").foregroundColor(Theme.primary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Active Area").font(.blCaption).foregroundColor(Theme.textMuted)
                    Text(vm.activeArea?.title ?? "—").font(.blHeadline).foregroundColor(Theme.textTitle)
                }
                Spacer()
                Image(systemName: "chevron.down").font(.bl(13, .bold)).foregroundColor(Theme.textMuted)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.border, lineWidth: 1))
        }
    }
}

struct EmptyAreaState: View {
    @EnvironmentObject var nav: Navigator
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle().fill(Theme.primary.opacity(0.12)).frame(width: 110, height: 110)
                Image(systemName: "square.dashed").font(.bl(46, .bold)).foregroundColor(Theme.primary)
            }
            Text("No area yet").font(.blTitle).foregroundColor(Theme.textTitle)
            Text("Create a paving area first — then set its pattern, sub-base, falls and reports here.")
                .font(.blBody).foregroundColor(Theme.textMuted)
                .multilineTextAlignment(.center).padding(.horizontal, 30)
            ActionButton(title: "Go to Areas", icon: "map.fill", fullWidth: false) {
                nav.go(.areas)
            }
        }
        .padding(30)
    }
}
