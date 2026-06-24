//
//  OnboardingView.swift
//  BuildingLays
//
//  Interactive "lay-pattern" onboarding: 4 screens that configure the app and
//  create the first area. Each screen has a distinct interaction (tap / drag /
//  scroll-scrub / multi-choice). Choices persist; never shown again once done.
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var vm: AppViewModel
    var onDone: () -> Void

    @State private var page = 0
    @State private var draft = Area()
    @State private var startMode = "Create Now"   // Create Now / Use Sample / Start Empty
    @State private var bgDrift = false

    var body: some View {
        ZStack {
            Theme.skyGradient.ignoresSafeArea()
            RadialGradient(gradient: Gradient(colors: [Theme.blueGlow, .clear]),
                           center: .topTrailing, startRadius: 10, endRadius: 420)
                .scaleEffect(bgDrift ? 1.2 : 0.85)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // top bar: skip
                HStack {
                    Spacer()
                    Button("Skip") { finish(skip: true) }
                        .font(.bl(15, .semibold)).foregroundColor(Theme.textMuted)
                }
                .padding(.horizontal, 22).padding(.top, 12)

                TabView(selection: $page) {
                    O1UseType(draft: $draft, startMode: $startMode).tag(0)
                    O2AreaSize(draft: $draft).environmentObject(vm).tag(1)
                    O3Pattern(draft: $draft).environmentObject(vm).tag(2)
                    O4FirstRecord(draft: $draft, startMode: $startMode).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                // dots
                HStack(spacing: 8) {
                    ForEach(0..<4) { i in
                        Capsule()
                            .fill(i == page ? Theme.action : Theme.border)
                            .frame(width: i == page ? 22 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                    }
                }
                .padding(.vertical, 14)

                // nav buttons
                HStack(spacing: 12) {
                    if page > 0 {
                        GhostButton(title: "Back", icon: "chevron.left", color: Theme.primary, fullWidth: false) {
                            withAnimation { page -= 1 }
                        }
                    }
                    ActionButton(title: ctaTitle, icon: ctaIcon) {
                        if page < 3 { withAnimation { page += 1 } } else { finish(skip: false) }
                    }
                }
                .padding(.horizontal, 22).padding(.bottom, 22)
            }
        }
        .onAppear {
            draft.useType = vm.defaultUse
            draft.pattern = vm.defaultPattern
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { bgDrift = true }
        }
        .onDisappear { bgDrift = false }
    }

    private var ctaTitle: String {
        switch page {
        case 0: return "Enter \(draft.useType.rawValue)"
        case 1: return "Set Area"
        case 2: return "Set Pattern"
        default: return "Create Area Record"
        }
    }
    private var ctaIcon: String {
        page < 3 ? "arrow.right" : "checkmark.circle.fill"
    }

    private func finish(skip: Bool) {
        // persist chosen defaults
        vm.defaultUse = draft.useType
        vm.defaultPattern = draft.pattern

        if !skip {
            switch startMode {
            case "Use Sample":
                vm.addArea(vm.makeSampleArea())
            case "Start Empty":
                break // no area created
            default:
                var a = draft
                if a.title.trimmingCharacters(in: .whitespaces).isEmpty { a.title = "My First Area" }
                a.digDepth = a.useType.defaultDigDepth
                a.subBaseThickness = a.useType.defaultSubBase
                vm.addArea(a)
            }
        }
        Haptics.success()
        onDone()
    }
}

// MARK: - O1 Use Type (tap-to-trigger)

private struct O1UseType: View {
    @Binding var draft: Area
    @Binding var startMode: String
    @State private var burst = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                OnbHeader(step: "01", title: "Pave Lay Entry",
                          text: "Turn a yard into a clear paving plan. No sign-up.")

                // live preview — pie thickness changes with use type
                BLCard {
                    HStack(spacing: 16) {
                        CrossSectionView(area: previewArea, animated: false)
                            .frame(width: 120, height: 150)
                            .scaleEffect(burst ? 1 : 0.9)
                        VStack(alignment: .leading, spacing: 8) {
                            Label(draft.useType.rawValue, systemImage: draft.useType.icon)
                                .font(.blHeadline).foregroundColor(Theme.textTitle)
                            Text(draft.useType.blurb).font(.blCaption).foregroundColor(Theme.textMuted)
                            Divider()
                            Text("Dig ≈ \(Int(draft.useType.defaultDigDepth)) mm").font(.blCaption).foregroundColor(Theme.primary)
                            Text("Base ≈ \(Int(draft.useType.defaultSubBase)) mm").font(.blCaption).foregroundColor(Theme.primary)
                        }
                        Spacer()
                    }
                }

                Text("Use Type — tap to set the build-up").font(.blCaption).foregroundColor(Theme.textMuted)
                VStack(spacing: 10) {
                    ForEach(UseType.allCases) { use in
                        UseCard(use: use, selected: draft.useType == use) {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                draft.useType = use
                                burst = false
                            }
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { burst = true }
                        }
                    }
                }

                ChipPicker(title: "Use Frequency", options: ["One-off", "Seasonal", "Frequent"],
                           selection: bindFreq, accent: Theme.secondary)
                ChipPicker(title: "Start Mode", options: ["Create Now", "Use Sample", "Start Empty"],
                           selection: $startMode)
            }
            .padding(.horizontal, 22).padding(.bottom, 30)
        }
        .onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { burst = true } }
        .onDisappear { burst = false }
    }

    private var previewArea: Area {
        var a = draft
        a.subBaseThickness = draft.useType.defaultSubBase
        a.digDepth = draft.useType.defaultDigDepth
        return a
    }
    @State private var freq = "Seasonal"
    private var bindFreq: Binding<String> { $freq }
}

private struct UseCard: View {
    let use: UseType
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(selected ? Theme.action : Theme.bgSecondary)
                        .frame(width: 46, height: 46)
                    Image(systemName: use.icon)
                        .font(.bl(20, .bold)).foregroundColor(selected ? .white : Theme.primary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(use.rawValue).font(.blHeadline).foregroundColor(Theme.textTitle)
                    Text(use.blurb).font(.blCaption).foregroundColor(Theme.textMuted)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.bl(20)).foregroundColor(selected ? Theme.action : Theme.border)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 16)
                        .stroke(selected ? Theme.action : Theme.border, lineWidth: selected ? 2 : 1))
            .shadow(color: selected ? Theme.orangeGlow : Theme.shadow, radius: selected ? 10 : 5, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - O2 Area Size (drag to resize)

private struct O2AreaSize: View {
    @Binding var draft: Area
    @EnvironmentObject var vm: AppViewModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                OnbHeader(step: "02", title: "Area Size",
                          text: "Set the area to be paved. Drag the corner to resize.")

                BLCard {
                    VStack(spacing: 10) {
                        DraggableAreaPad(length: $draft.length, width: $draft.width)
                            .frame(height: 200)
                        HStack {
                            Label("\((draft.length * draft.width * draft.shape.areaFactor).fmt(1)) m²",
                                  systemImage: "square.dashed")
                                .font(.blHeadline).foregroundColor(Theme.primary)
                            Spacer()
                            Text("\(draft.length.fmt(1)) × \(draft.width.fmt(1)) m")
                                .font(.blCallout).foregroundColor(Theme.textMuted)
                        }
                    }
                }

                HStack(spacing: 12) {
                    BLNumberField(title: "Length", value: $draft.length, unit: "m", icon: "arrow.left.and.right")
                    BLNumberField(title: "Width", value: $draft.width, unit: "m", icon: "arrow.up.and.down")
                }
                ChipPicker(title: "Shape", options: AreaShape.allCases.map { $0.rawValue },
                           selection: shapeBinding, accent: Theme.secondary)
                ChipPicker(title: "Units", options: UnitSystem.allCases.map { $0.rawValue },
                           selection: unitsBinding)
            }
            .padding(.horizontal, 22).padding(.bottom, 30)
        }
    }

    private var shapeBinding: Binding<String> {
        Binding(get: { draft.shape.rawValue },
                set: { draft.shape = AreaShape(rawValue: $0) ?? .rectangle })
    }
    private var unitsBinding: Binding<String> {
        Binding(get: { vm.units.rawValue },
                set: { vm.units = UnitSystem(rawValue: $0) ?? .metric })
    }
}

private struct DraggableAreaPad: View {
    @Binding var length: Double
    @Binding var width: Double

    var body: some View {
        GeometryReader { geo in
            let maxW = geo.size.width, maxH = geo.size.height
            let w = CGFloat(min(max(width / 10, 0.15), 1)) * maxW
            let h = CGFloat(min(max(length / 12, 0.15), 1)) * maxH
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12).fill(Theme.bgSecondary)
                ZStack(alignment: .bottomTrailing) {
                    PaverFieldView(pattern: .stretcher, cell: 9, reveal: 1)
                        .frame(width: w, height: h)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.restraint, lineWidth: 3))
                    // drag handle
                    ZStack {
                        Circle().fill(Theme.action).frame(width: 28, height: 28)
                            .shadow(color: Theme.orangeGlow, radius: 6)
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.bl(11, .bold)).foregroundColor(.white)
                    }
                    .offset(x: 14, y: 14)
                }
                .frame(width: w, height: h, alignment: .topLeading)
                .gesture(
                    DragGesture()
                        .onChanged { v in
                            width = Double(min(max(v.location.x / maxW, 0.15), 1)) * 10
                            length = Double(min(max(v.location.y / maxH, 0.15), 1)) * 12
                        }
                )
            }
        }
    }
}

// MARK: - O3 Pattern (scroll-driven select + live reassembly)

private struct O3Pattern: View {
    @Binding var draft: Area
    @EnvironmentObject var vm: AppViewModel
    @State private var reveal: Double = 0

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                OnbHeader(step: "03", title: "Paving Pattern",
                          text: "Pick the laying pattern — it reassembles live.")

                BLCard {
                    ZStack {
                        PaverFieldView(pattern: draft.pattern, cell: 15, reveal: reveal, showCuts: true)
                            .frame(height: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        VStack { Spacer()
                            Text(draft.pattern.note).font(.blCaption).foregroundColor(.white)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Capsule().fill(Color.black.opacity(0.4)))
                                .padding(.bottom, 8)
                        }
                    }
                }

                Text("Pattern — swipe the row to compare").font(.blCaption).foregroundColor(Theme.textMuted)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(PatternType.allCases) { p in
                            PatternPreviewCard(pattern: p, selected: draft.pattern == p) {
                                draft.pattern = p
                                reveal = 0
                                withAnimation(.easeOut(duration: 0.7)) { reveal = 1 }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                ChipPicker(title: "Paver Size", options: PaverSize.allCases.map { $0.rawValue },
                           selection: paverBinding, accent: Theme.secondary)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Cut Allowance").font(.blCaption).foregroundColor(Theme.textMuted)
                        Spacer()
                        Text("\(Int(draft.cutPercent))%").font(.blCallout).foregroundColor(Theme.action)
                    }
                    Slider(value: $draft.cutPercent, in: 0...20, step: 1).accentColor(Theme.action)
                }

                ChipPicker(title: "Default View", options: ["Top", "Cross-section"],
                           selection: viewBinding)
            }
            .padding(.horizontal, 22).padding(.bottom, 30)
        }
        .onAppear { reveal = 0; withAnimation(.easeOut(duration: 0.9)) { reveal = 1 } }
        .onDisappear { reveal = 0 }
    }

    private var paverBinding: Binding<String> {
        Binding(get: { draft.paverSize.rawValue },
                set: { draft.paverSize = PaverSize(rawValue: $0) ?? .brick })
    }
    @State private var defaultView = "Top"
    private var viewBinding: Binding<String> { $defaultView }
}

private struct PatternPreviewCard: View {
    let pattern: PatternType
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            VStack(spacing: 6) {
                PaverFieldView(pattern: pattern, cell: 7, reveal: 1)
                    .frame(width: 96, height: 70)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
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

// MARK: - O4 First Record

private struct O4FirstRecord: View {
    @Binding var draft: Area
    @Binding var startMode: String
    @State private var showPhoto = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                OnbHeader(step: "04", title: "First Area Record",
                          text: "Create one area now, load a sample, or start empty.")

                VStack(spacing: 10) {
                    ModeRow(title: "Create Now", subtitle: "Use the area you just set up",
                            icon: "plus.circle.fill", selected: startMode == "Create Now") { startMode = "Create Now" }
                    ModeRow(title: "Use Sample", subtitle: "Load a driveway with herringbone + falls",
                            icon: "square.grid.3x3.fill", selected: startMode == "Use Sample") { startMode = "Use Sample" }
                    ModeRow(title: "Start Empty", subtitle: "Go straight to the app",
                            icon: "tray.fill", selected: startMode == "Start Empty") { startMode = "Start Empty" }
                }

                if startMode == "Create Now" {
                    BLCard {
                        VStack(alignment: .leading, spacing: 14) {
                            BLTextField(title: "Area Title", placeholder: "e.g. Front Path",
                                        text: $draft.title, icon: "textformat")
                            HStack(spacing: 14) {
                                Button { showPhoto = true } label: {
                                    HStack { PhotoThumb(data: draft.coverImage, size: 54)
                                        Text(draft.coverImage == nil ? "Add Photo" : "Change")
                                            .font(.blCallout).foregroundColor(Theme.primary) }
                                }
                                Spacer()
                            }
                            DatePicker("Date", selection: $draft.createdDate, displayedComponents: .date)
                                .font(.blCallout).foregroundColor(Theme.textBody)
                                .accentColor(Theme.primary)
                            ChipPicker(title: "Priority", options: Priority.allCases.map { $0.rawValue },
                                       selection: priorityBinding, accent: Theme.secondary)
                        }
                    }
                }
            }
            .padding(.horizontal, 22).padding(.bottom, 30)
        }
        .sheet(isPresented: $showPhoto) {
            PhotoSourceSheet(imageData: $draft.coverImage)
        }
    }

    private var priorityBinding: Binding<String> {
        Binding(get: { draft.priority.rawValue },
                set: { draft.priority = Priority(rawValue: $0) ?? .medium })
    }
}

private struct ModeRow: View {
    let title: String, subtitle: String, icon: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: { Haptics.tap(); withAnimation { action() } }) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.bl(20, .bold))
                    .foregroundColor(selected ? Theme.action : Theme.primary).frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.blHeadline).foregroundColor(Theme.textTitle)
                    Text(subtitle).font(.blCaption).foregroundColor(Theme.textMuted)
                }
                Spacer()
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundColor(selected ? Theme.action : Theme.border)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 16)
                        .stroke(selected ? Theme.action : Theme.border, lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Shared header

private struct OnbHeader: View {
    let step: String, title: String, text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("STEP \(step)").font(.bl(12, .heavy)).foregroundColor(Theme.action)
            Text(title).font(.bl(27, .heavy)).foregroundColor(Theme.textTitle)
            Text(text).font(.blBody).foregroundColor(Theme.textMuted)
        }
        .padding(.top, 6)
    }
}
