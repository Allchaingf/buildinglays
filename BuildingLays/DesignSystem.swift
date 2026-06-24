//
//  DesignSystem.swift
//  BuildingLays
//
//  Central color palette, typography, gradients and reusable UI components.
//  All colors adapt to light / dark automatically via dynamic UIColor providers,
//  so `.preferredColorScheme` switching in Settings recolors the whole app.
//

import SwiftUI

// MARK: - Hex helpers

extension UIColor {
    convenience init(hexString: String) {
        var s = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var rgb: UInt64 = 0
        Scanner(string: s).scanHexInt64(&rgb)
        let r, g, b, a: CGFloat
        if s.count == 8 {
            r = CGFloat((rgb & 0xFF000000) >> 24) / 255
            g = CGFloat((rgb & 0x00FF0000) >> 16) / 255
            b = CGFloat((rgb & 0x0000FF00) >> 8) / 255
            a = CGFloat(rgb & 0x000000FF) / 255
        } else {
            r = CGFloat((rgb & 0xFF0000) >> 16) / 255
            g = CGFloat((rgb & 0x00FF00) >> 8) / 255
            b = CGFloat(rgb & 0x0000FF) / 255
            a = 1
        }
        self.init(red: r, green: g, blue: b, alpha: a)
    }
}

extension Color {
    init(hex: String) { self.init(UIColor(hexString: hex)) }

    /// Dynamic color: returns the light value in light mode, dark value in dark mode.
    static func dynamic(_ light: String, _ dark: String) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hexString: dark) : UIColor(hexString: light)
        })
    }
}

// MARK: - Palette

/// `Theme` — the Building Lays palette. Construction / blue dominant / light, with a
/// matching dark variant so theme switching is visually meaningful.
enum Theme {
    // Backgrounds
    static let bg          = Color.dynamic("#F3F8FD", "#0E1726")
    static let bgSecondary = Color.dynamic("#E7F0FB", "#13233B")
    static let bgDepth     = Color.dynamic("#DAE8F6", "#0A1422")

    // Cards
    static let card        = Color.dynamic("#FFFFFF", "#182740")
    static let cardHover   = Color.dynamic("#F4F9FE", "#213354")
    static let border      = Color.dynamic("#C9DCEF", "#2C3F66")
    static let divider     = Color.dynamic("#E2ECF7", "#23344F")

    // Primary (blue)
    static let primary     = Color.dynamic("#1F6FE0", "#3C82F0")
    static let primaryDeep = Color.dynamic("#1557BC", "#1E54E6")
    static let primarySoft = Color.dynamic("#5C9BF0", "#6E9BFF")

    // Action (orange) — main CTAs
    static let action      = Color(hex: "#F77A1E")
    static let actionDeep  = Color(hex: "#E0650C")
    static let actionSoft  = Color(hex: "#FF9A4D")

    // Secondary (yellow)
    static let secondary     = Color(hex: "#F6BE24")
    static let secondarySoft = Color(hex: "#FFD862")

    // Domain accents
    static let stone     = Color(hex: "#B9A07E")   // pavers
    static let stoneDeep = Color(hex: "#9A8260")
    static let water     = Color(hex: "#34A8E0")   // falls / drainage
    static let restraint = Color(hex: "#F77A1E")   // edge restraints

    // Status
    static let ok       = Color(hex: "#2FA85A")
    static let working  = Color(hex: "#1F6FE0")
    static let warn     = Color(hex: "#F6BE24")
    static let defect   = Color(hex: "#EF4444")

    // Text
    static let textTitle  = Color.dynamic("#102A4A", "#EAF1FF")
    static let textBody   = Color.dynamic("#14315C", "#DCE7FF")
    static let textMuted  = Color.dynamic("#44587A", "#A9BCDC")
    static let textFaint  = Color.dynamic("#8AA0BE", "#647499")

    // Button label colors
    static let onPrimary   = Color.white
    static let onAction    = Color(hex: "#0E2440")
    static let onSecondary = Color(hex: "#1A2E12")

    // Gradients
    static var primaryGradient: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [primarySoft, primary, primaryDeep]),
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var actionGradient: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [actionSoft, action, actionDeep]),
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var skyGradient: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [bg, bgSecondary]),
                       startPoint: .top, endPoint: .bottom)
    }
    static var stoneGradient: LinearGradient {
        LinearGradient(gradient: Gradient(colors: [Color(hex: "#C9B292"), stone, stoneDeep]),
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // Effects
    static let blueGlow   = Color(hex: "#1F6FE0").opacity(0.18)
    static let orangeGlow = Color(hex: "#F77A1E").opacity(0.26)
    static let shadow     = Color(hex: "#14315C").opacity(0.10)
}

// MARK: - Typography

extension Font {
    static func bl(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
    static let blLargeTitle = Font.bl(30, .heavy)
    static let blTitle      = Font.bl(23, .bold)
    static let blHeadline   = Font.bl(18, .semibold)
    static let blBody       = Font.bl(15, .regular)
    static let blCallout    = Font.bl(14, .medium)
    static let blCaption    = Font.bl(12, .medium)
}

// MARK: - Haptics

enum Haptics {
    /// Toggled live by the Settings haptics switch (via AppViewModel).
    static var enabled = true
    static func tap() {
        guard enabled else { return }
        let g = UIImpactFeedbackGenerator(style: .light); g.impactOccurred()
    }
    static func success() {
        guard enabled else { return }
        let g = UINotificationFeedbackGenerator(); g.notificationOccurred(.success)
    }
    static func warning() {
        guard enabled else { return }
        let g = UINotificationFeedbackGenerator(); g.notificationOccurred(.warning)
    }
}

// MARK: - Card

struct BLCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
            .shadow(color: Theme.shadow, radius: 10, x: 0, y: 6)
    }
}

// MARK: - Buttons

/// Bright-orange main call-to-action.
struct ActionButton: View {
    let title: String
    var icon: String? = nil
    var fullWidth: Bool = true
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button {
            Haptics.tap(); action()
        } label: {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon).font(.bl(16, .bold)) }
                Text(title).font(.bl(16, .bold))
            }
            .foregroundColor(Theme.onAction)
            .padding(.vertical, 15)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.horizontal, fullWidth ? 0 : 22)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Theme.actionGradient)
            )
            .shadow(color: Theme.orangeGlow, radius: pressed ? 4 : 12, x: 0, y: 6)
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(PressStyle(pressed: $pressed))
    }
}

/// Solid blue primary button.
struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    var fullWidth: Bool = true
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button {
            Haptics.tap(); action()
        } label: {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon).font(.bl(15, .bold)) }
                Text(title).font(.bl(15, .semibold))
            }
            .foregroundColor(Theme.onPrimary)
            .padding(.vertical, 13)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.horizontal, fullWidth ? 0 : 20)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.primaryGradient)
            )
            .shadow(color: Theme.blueGlow, radius: pressed ? 3 : 8, x: 0, y: 4)
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(PressStyle(pressed: $pressed))
    }
}

/// Yellow secondary / "Keep" button (outlined-pill look).
struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    var fullWidth: Bool = true
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button {
            Haptics.tap(); action()
        } label: {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon).font(.bl(14, .bold)) }
                Text(title).font(.bl(14, .semibold))
            }
            .foregroundColor(Theme.onSecondary)
            .padding(.vertical, 12)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.horizontal, fullWidth ? 0 : 18)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Theme.secondary)
            )
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(PressStyle(pressed: $pressed))
    }
}

/// Ghost / outline button for tertiary actions ("Clear Fields").
struct GhostButton: View {
    let title: String
    var icon: String? = nil
    var color: Color = Theme.primary
    var fullWidth: Bool = true
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button {
            Haptics.tap(); action()
        } label: {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon).font(.bl(14, .semibold)) }
                Text(title).font(.bl(14, .semibold))
            }
            .foregroundColor(color)
            .padding(.vertical, 12)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.horizontal, fullWidth ? 0 : 18)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(color.opacity(0.5), lineWidth: 1.4)
            )
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(PressStyle(pressed: $pressed))
    }
}

struct PressStyle: ButtonStyle {
    @Binding var pressed: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { newValue in
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = newValue }
            }
    }
}

// MARK: - Inputs

struct BLTextField: View {
    let title: String
    var placeholder: String = ""
    @Binding var text: String
    var icon: String? = nil
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.blCaption).foregroundColor(Theme.textMuted)
            HStack(spacing: 10) {
                if let icon = icon {
                    Image(systemName: icon).font(.bl(14)).foregroundColor(Theme.primary)
                }
                TextField(placeholder, text: $text)
                    .font(.blBody)
                    .foregroundColor(Theme.textBody)
                    .keyboardType(keyboard)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bgSecondary))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
        }
    }
}

/// Numeric field bound to a Double via a text proxy so users can clear / type freely.
struct BLNumberField: View {
    let title: String
    @Binding var value: Double
    var unit: String = ""
    var icon: String? = nil
    @State private var text: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.blCaption).foregroundColor(Theme.textMuted)
            HStack(spacing: 10) {
                if let icon = icon {
                    Image(systemName: icon).font(.bl(14)).foregroundColor(Theme.primary)
                }
                TextField("0", text: $text)
                    .font(.blBody)
                    .foregroundColor(Theme.textBody)
                    .keyboardType(.decimalPad)
                    .onChange(of: text) { newValue in
                        let cleaned = newValue.replacingOccurrences(of: ",", with: ".")
                        value = Double(cleaned) ?? 0
                    }
                if !unit.isEmpty {
                    Text(unit).font(.blCaption).foregroundColor(Theme.textFaint)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bgSecondary))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
        }
        .onAppear { text = value == 0 ? "" : trimmed(value) }
    }

    private func trimmed(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.2f", v)
    }
}

/// Segmented chip picker that works for any CaseIterable-ish list of strings.
struct ChipPicker: View {
    let title: String
    let options: [String]
    @Binding var selection: String
    var accent: Color = Theme.action

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.blCaption).foregroundColor(Theme.textMuted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { opt in
                        let on = opt == selection
                        Text(opt)
                            .font(.bl(13, on ? .bold : .medium))
                            .foregroundColor(on ? Theme.onAction : Theme.textMuted)
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 11)
                                    .fill(on ? accent : Theme.bgSecondary)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 11)
                                    .stroke(on ? Color.clear : Theme.border, lineWidth: 1)
                            )
                            .onTapGesture {
                                Haptics.tap()
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                    selection = opt
                                }
                            }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}

// MARK: - Headers & chips

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 10) {
            if let icon = icon {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(Theme.primary.opacity(0.14))
                        .frame(width: 34, height: 34)
                    Image(systemName: icon).font(.bl(15, .bold)).foregroundColor(Theme.primary)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.blHeadline).foregroundColor(Theme.textTitle)
                if let subtitle = subtitle {
                    Text(subtitle).font(.blCaption).foregroundColor(Theme.textMuted)
                }
            }
            Spacer()
        }
    }
}

struct StatChip: View {
    let value: String
    let label: String
    var color: Color = Theme.primary
    var icon: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let icon = icon {
                Image(systemName: icon).font(.bl(15, .bold)).foregroundColor(color)
            }
            Text(value).font(.bl(20, .heavy)).foregroundColor(Theme.textTitle)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(label).font(.blCaption).foregroundColor(Theme.textMuted)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(color.opacity(0.10)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.22), lineWidth: 1))
    }
}

struct StatusBadge: View {
    let status: AreaStatus
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(status.color).frame(width: 7, height: 7)
            Text(status.label).font(.bl(11, .bold)).foregroundColor(status.color)
        }
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(Capsule().fill(status.color.opacity(0.14)))
    }
}

/// A small saved-confirmation toast.
struct ToastView: View {
    let message: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundColor(.white)
            Text(message).font(.bl(14, .semibold)).foregroundColor(.white)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(Capsule().fill(Theme.ok))
        .shadow(color: Theme.ok.opacity(0.4), radius: 12, x: 0, y: 6)
    }
}

// MARK: - Toast modifier

struct ToastModifier: ViewModifier {
    @Binding var message: String?
    func body(content: Content) -> some View {
        ZStack {
            content
            if let msg = message {
                VStack {
                    Spacer()
                    ToastView(message: msg)
                        .padding(.bottom, 110)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        withAnimation(.easeInOut) { message = nil }
                    }
                }
            }
        }
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View {
        modifier(ToastModifier(message: message))
    }
    /// Hide the keyboard helper.
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                        to: nil, from: nil, for: nil)
    }
}
