//
//  SettingsView.swift
//  BuildingLays
//
//  Every control here has a real effect: theme switching applies app-wide via
//  preferredColorScheme, units/currency change displayed values everywhere,
//  haptics toggle gates feedback, notifications use UNUserNotificationCenter, and
//  data export/clear act on the local JSON store. No account, no network.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var vm: AppViewModel
    @ObservedObject private var notifier = NotificationManager.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var showShare = false
    @State private var exportURL: URL?
    @State private var showClearAlert = false
    @State private var toast: String?

    private let currencies = ["£", "$", "€", "₴", "zł"]

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {

                    // Appearance
                    SettingsCard(title: "Appearance", icon: "paintbrush.fill") {
                        EnumChips(title: "Theme", selection: $vm.themeMode, accent: Theme.primary)
                        HStack(spacing: 10) {
                            ForEach(ThemeMode.allCases) { mode in
                                ThemePreview(mode: mode, selected: vm.themeMode == mode) {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { vm.themeMode = mode }
                                }
                            }
                        }
                    }

                    // Units & currency
                    SettingsCard(title: "Units & Currency", icon: "ruler.fill") {
                        EnumChips(title: "Measurement", selection: $vm.units, accent: Theme.secondary)
                        ChipPicker(title: "Currency", options: currencies, selection: $vm.currency, accent: Theme.primary)
                        Text("Example: \(vm.len(5)) × \(vm.len(4)) = \(vm.areaStr(20)) • \(vm.mass(2.4)) • \(vm.money(1850))")
                            .font(.blCaption).foregroundColor(Theme.textMuted)
                    }

                    // Defaults
                    SettingsCard(title: "Defaults for New Areas", icon: "square.grid.3x3.fill") {
                        EnumChips(title: "Use Type", selection: $vm.defaultUse, accent: Theme.action)
                        EnumChips(title: "Pattern", selection: $vm.defaultPattern, accent: Theme.secondary)
                    }

                    // Feedback
                    SettingsCard(title: "Feedback", icon: "hand.tap.fill") {
                        BLToggle(title: "Haptics", subtitle: "Vibration feedback on taps",
                                 icon: "hand.tap.fill", isOn: $vm.hapticsOn)
                    }

                    // Notifications
                    SettingsCard(title: "Notifications", icon: "bell.fill") {
                        HStack(spacing: 12) {
                            Image(systemName: notifier.authorized ? "bell.badge.fill" : "bell.slash.fill")
                                .font(.bl(18, .bold)).foregroundColor(notifier.authorized ? Theme.ok : Theme.warn)
                            Text(notifier.authorized ? "Allowed" : "Not allowed")
                                .font(.blCallout).foregroundColor(Theme.textBody)
                            Spacer()
                            if !notifier.authorized {
                                PrimaryButton(title: "Enable", fullWidth: false) {
                                    notifier.requestAuthorization { granted in
                                        toast = granted ? "Notifications enabled" : "Enable in iOS Settings"
                                    }
                                }
                            }
                        }
                        GhostButton(title: "Cancel all reminders", icon: "bell.slash", color: Theme.defect) {
                            NotificationManager.shared.cancelAll()
                            vm.reminders.removeAll()
                            Haptics.warning(); toast = "All reminders cancelled"
                        }
                    }

                    // Data
                    SettingsCard(title: "Data", icon: "externaldrive.fill") {
                        Text("\(vm.areas.count) area(s) • \(vm.reminders.count) reminder(s) stored locally on this device.")
                            .font(.blCaption).foregroundColor(Theme.textMuted)
                        ActionButton(title: "Export Data (JSON)", icon: "square.and.arrow.up") {
                            if let url = vm.exportDataURL() { exportURL = url; showShare = true }
                            else { toast = "Nothing to export" }
                        }
                        GhostButton(title: "Show onboarding again", icon: "arrow.counterclockwise", color: Theme.primary) {
                            hasCompletedOnboarding = false; Haptics.tap(); toast = "Onboarding will show next launch"
                        }
                        GhostButton(title: "Clear all data", icon: "trash.fill", color: Theme.defect) {
                            showClearAlert = true
                        }
                    }

                    // About
                    SettingsCard(title: "About", icon: "info.circle.fill") {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(Theme.actionGradient).frame(width: 44, height: 44)
                                Image(systemName: "square.grid.3x3.fill").font(.bl(20, .bold)).foregroundColor(.white)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Building Lays").font(.blHeadline).foregroundColor(Theme.textTitle)
                                Text("Version 1.0 • Local only").font(.blCaption).foregroundColor(Theme.textMuted)
                            }
                            Spacer()
                        }
                        Label("All records, photos and PDFs stay on this device. No account, no network.",
                              systemImage: "lock.shield.fill")
                            .font(.blCaption).foregroundColor(Theme.textMuted)
                        Text("Estimates are guidance for planning, not a substitute for a qualified groundworker.")
                            .font(.blCaption).foregroundColor(Theme.textFaint)
                    }
                }
                .padding(18).padding(.bottom, 40)
            }
        }
        .navigationBarTitle("Settings", displayMode: .inline)
        .onAppear { notifier.refreshStatus() }
        .sheet(isPresented: $showShare) {
            if let url = exportURL { ShareSheet(items: [url]) }
        }
        .alert(isPresented: $showClearAlert) {
            Alert(title: Text("Clear all data?"),
                  message: Text("This permanently removes every area and reminder from this device."),
                  primaryButton: .destructive(Text("Clear")) {
                    vm.clearAllData(); Haptics.warning(); toast = "All data cleared"
                  },
                  secondaryButton: .cancel())
        }
        .toast($toast)
    }
}

// MARK: - Settings card

struct SettingsCard<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder var content: Content
    var body: some View {
        BLCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: title, icon: icon)
                content
            }
        }
    }
}

// MARK: - Theme preview swatch

struct ThemePreview: View {
    let mode: ThemeMode
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(swatchBG)
                        .frame(height: 54)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? Theme.primary : Theme.border, lineWidth: selected ? 2 : 1))
                    Image(systemName: mode.icon).font(.bl(18, .bold)).foregroundColor(swatchFG)
                }
                Text(mode.rawValue).font(.bl(12, selected ? .bold : .medium))
                    .foregroundColor(selected ? Theme.primary : Theme.textMuted)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .frame(maxWidth: .infinity)
    }
    private var swatchBG: Color {
        switch mode {
        case .light: return Color(hex: "#F3F8FD")
        case .dark: return Color(hex: "#0E1726")
        case .system: return Color(hex: "#8AA0BE")
        }
    }
    private var swatchFG: Color {
        switch mode {
        case .light: return Color(hex: "#1F6FE0")
        case .dark: return Color(hex: "#5C9BF0")
        case .system: return .white
        }
    }
}
