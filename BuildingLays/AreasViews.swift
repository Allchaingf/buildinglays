//
//  AreasViews.swift
//  BuildingLays
//
//  The "Areas" tab: the area database, the Area Detail hub (17), the new-area
//  flow, and the per-area functional screens reachable from the hub —
//  Dimensions (01), Photo Markup (02), Edge Restraints (08), Compaction (09),
//  Cuts & Borders (10), Layout Board (14), Build Sequence (15), Defect Note (16)
//  and Approval Signoff (18). Every control writes straight back into the model.
//

import SwiftUI

// MARK: - Reusable styled NavigationLink button

struct NavLinkButton<Destination: View>: View {
    let title: String
    var icon: String = "arrow.right.circle.fill"
    var color: Color = Theme.primary
    let destination: Destination

    init(title: String, icon: String = "arrow.right.circle.fill",
         color: Color = Theme.primary, @ViewBuilder destination: () -> Destination) {
        self.title = title; self.icon = icon; self.color = color
        self.destination = destination()
    }

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 8) {
                Image(systemName: icon).font(.bl(15, .bold))
                Text(title).font(.bl(15, .semibold))
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.bl(12, .bold)).opacity(0.7)
            }
            .foregroundColor(.white)
            .padding(.vertical, 13).padding(.horizontal, 16)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(color))
            .shadow(color: color.opacity(0.3), radius: 8, y: 4)
        }
    }
}

// MARK: - Areas tab root

struct AreasListView: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @State private var showNew = false
    @State private var toast: String?

    var body: some View {
        NavigationView {
            ZStack {
                Theme.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        AreaSummaryHeader()
                        HStack {
                            Text("Your Areas").font(.blTitle).foregroundColor(Theme.textTitle)
                            Spacer()
                            Text("\(vm.areas.count)").font(.blHeadline).foregroundColor(Theme.textMuted)
                        }
                        if vm.areas.isEmpty {
                            emptyState
                        } else {
                            ForEach(vm.areas) { area in
                                if let b = vm.binding(for: area.id) {
                                    NavigationLink(destination: AreaDetailView(area: b)) {
                                        AreaRowCard(area: area)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                        }
                        ActionButton(title: "New Area", icon: "plus.circle.fill") { showNew = true }
                            .padding(.top, 4)
                    }
                    .padding(18).padding(.bottom, 36)
                }
            }
            .navigationBarTitle("Areas", displayMode: .inline)
            .navigationBarItems(trailing:
                NavigationLink(destination: SettingsView()) {
                    Image(systemName: "gearshape.fill").font(.bl(17, .semibold)).foregroundColor(Theme.primary)
                }
            )
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showNew) {
            NewAreaSheet { toast = "Area created" }.environmentObject(vm)
        }
        .toast($toast)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(Theme.primary.opacity(0.12)).frame(width: 96, height: 96)
                Image(systemName: "square.dashed").font(.bl(40, .bold)).foregroundColor(Theme.primary)
            }
            Text("No areas yet").font(.blHeadline).foregroundColor(Theme.textTitle)
            Text("Add a path, patio or driveway to plan its full paving build-up.")
                .font(.blCaption).foregroundColor(Theme.textMuted)
                .multilineTextAlignment(.center).padding(.horizontal, 20)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 24)
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.border, lineWidth: 1))
    }
}

// MARK: - Summary header

struct AreaSummaryHeader: View {
    @EnvironmentObject var vm: AppViewModel

    private var totalArea: Double {
        vm.areas.reduce(0) { $0 + vm.result(for: $1).areaM2 }
    }
    private var avgReady: Double {
        guard !vm.areas.isEmpty else { return 0 }
        return vm.areas.reduce(0) { $0 + PavingEngine.readiness($1) } / Double(vm.areas.count)
    }
    private var defects: Int {
        vm.areas.reduce(0) { $0 + $1.defects.count }
    }

    var body: some View {
        BLCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    ReadinessRing(progress: avgReady, size: 76, lineWidth: 8)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Building Lays").font(.bl(20, .heavy)).foregroundColor(Theme.textTitle)
                        Text("Lay it solid, drain it right.").font(.blCaption).foregroundColor(Theme.textMuted)
                    }
                    Spacer()
                }
                HStack(spacing: 10) {
                    StatChip(value: "\(vm.areas.count)", label: "Areas", color: Theme.primary, icon: "map.fill")
                    StatChip(value: vm.areaStr(totalArea), label: "Total paved", color: Theme.stoneDeep, icon: "square.grid.2x2.fill")
                    StatChip(value: "\(defects)", label: "Defects", color: defects > 0 ? Theme.defect : Theme.ok, icon: "exclamationmark.triangle.fill")
                }
            }
        }
    }
}

// MARK: - Area row card

struct AreaRowCard: View {
    @EnvironmentObject var vm: AppViewModel
    let area: Area

    var body: some View {
        let r = vm.result(for: area)
        return HStack(spacing: 14) {
            ZStack {
                if let data = area.coverImage, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    PaverFieldView(pattern: area.pattern, cell: 7, reveal: 1)
                }
            }
            .frame(width: 70, height: 70)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(area.title).font(.blHeadline).foregroundColor(Theme.textTitle).lineLimit(1)
                    Spacer()
                    StatusBadge(status: area.status)
                }
                HStack(spacing: 6) {
                    Label(area.useType.rawValue, systemImage: area.useType.icon)
                        .font(.blCaption).foregroundColor(Theme.textMuted)
                    Text("•").foregroundColor(Theme.textFaint)
                    Text(vm.areaStr(r.areaM2)).font(.blCaption).foregroundColor(Theme.textMuted)
                }
                HStack(spacing: 6) {
                    Circle().fill(area.priority.color).frame(width: 7, height: 7)
                    Text("\(area.pattern.rawValue) • \(r.paverTotal) pavers")
                        .font(.blCaption).foregroundColor(Theme.textFaint).lineLimit(1)
                }
            }
            Menu {
                Button { vm.duplicateArea(area) } label: { Label("Duplicate", systemImage: "doc.on.doc") }
                Button { vm.deleteArea(area) } label: { Label("Delete", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis.circle").font(.bl(18)).foregroundColor(Theme.textMuted)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
        .shadow(color: Theme.shadow, radius: 8, y: 4)
    }
}

// MARK: - New area sheet (Area Dimension Capture · 01 for a new record)

struct NewAreaSheet: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.presentationMode) private var presentationMode
    var onCreate: () -> Void

    @State private var draft = Area()

    var body: some View {
        NavigationView {
            ZStack {
                Theme.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        ScreenTitleBar(title: "New Area", subtitle: "Enter the area size and use.",
                                       icon: "plus.square.fill")
                        BLCard {
                            ZStack {
                                PaverFieldView(pattern: draft.pattern, cell: 12, reveal: 1)
                                    .frame(height: 140).clipShape(RoundedRectangle(cornerRadius: 12))
                                EdgeFrameView(on: true).padding(4)
                            }
                        }
                        BLTextField(title: "Project / Area", placeholder: "e.g. Front Path",
                                    text: $draft.title, icon: "textformat")
                        HStack(spacing: 12) {
                            BLNumberField(title: "Length", value: $draft.length, unit: vm.units.lengthUnit, icon: "arrow.left.and.right")
                            BLNumberField(title: "Width", value: $draft.width, unit: vm.units.lengthUnit, icon: "arrow.up.and.down")
                        }
                        EnumChips(title: "Use Type", selection: $draft.useType)
                        EnumChips(title: "Shape", selection: $draft.shape, accent: Theme.secondary)
                        BLSlider(title: "Tolerance / waste buffer", value: $draft.tolerance,
                                 range: 0...15, step: 1, unit: "%", accent: Theme.secondary)
                        ResultBanner(title: "Paved area",
                                     value: vm.areaStr(draft.length * draft.width * draft.shape.areaFactor),
                                     color: Theme.primary, icon: "square.dashed")
                        ActionButton(title: "Create Area", icon: "checkmark.circle.fill") { create() }
                        GhostButton(title: "Cancel", icon: "xmark", color: Theme.textMuted) {
                            presentationMode.wrappedValue.dismiss()
                        }
                    }
                    .padding(18).padding(.bottom, 30)
                }
            }
            .navigationBarTitle("Create Area", displayMode: .inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            draft.useType = vm.defaultUse
            draft.pattern = vm.defaultPattern
            draft.digDepth = vm.defaultUse.defaultDigDepth
            draft.subBaseThickness = vm.defaultUse.defaultSubBase
        }
    }

    private func create() {
        var a = draft
        if a.title.trimmingCharacters(in: .whitespaces).isEmpty { a.title = "New Area" }
        a.digDepth = a.useType.defaultDigDepth
        a.subBaseThickness = a.useType.defaultSubBase
        vm.addArea(a)
        Haptics.success()
        onCreate()
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Area Detail hub (17)

struct AreaDetailView: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @Binding var area: Area
    @State private var toast: String?
    @State private var showPhoto = false

    private let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        let r = vm.result(for: area)
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // summary
                    BLCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 14) {
                                ReadinessRing(progress: r.readiness, size: 86)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(area.title).font(.bl(20, .heavy)).foregroundColor(Theme.textTitle)
                                    StatusBadge(status: area.status)
                                    Text("\(area.useType.rawValue) • \(area.pattern.rawValue)")
                                        .font(.blCaption).foregroundColor(Theme.textMuted)
                                }
                                Spacer()
                            }
                            HStack(spacing: 16) {
                                CrossSectionView(area: area).frame(width: 96, height: 150)
                                VStack(alignment: .leading, spacing: 8) {
                                    DetailStat(label: "Paved area", value: vm.areaStr(r.areaM2), icon: "square.dashed")
                                    DetailStat(label: "Pavers", value: "\(r.paverTotal) pcs", icon: "square.grid.3x3.fill")
                                    DetailStat(label: "Sub-base", value: vm.mass(r.subBaseTonnes), icon: "square.stack.3d.up.fill")
                                    DetailStat(label: "Est. cost", value: vm.money(r.grandTotal), icon: "creditcard.fill")
                                }
                                Spacer()
                            }
                        }
                    }

                    // status & priority
                    BLCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Status & Priority", icon: "flag.fill")
                            EnumChips(title: "Status", selection: $area.status, accent: Theme.primary)
                            EnumChips(title: "Priority", selection: $area.priority, accent: Theme.secondary)
                        }
                    }

                    // cover photo + notes
                    BLCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Cover & Notes", icon: "photo.fill")
                            HStack(spacing: 12) {
                                Button { showPhoto = true } label: {
                                    PhotoThumb(data: area.coverImage, size: 72)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(area.coverImage == nil ? "Add a cover photo" : "Tap photo to change")
                                        .font(.blCaption).foregroundColor(Theme.textMuted)
                                    if area.coverImage != nil {
                                        GhostButton(title: "Remove", icon: "trash", color: Theme.defect, fullWidth: false) {
                                            area.coverImage = nil
                                        }
                                    }
                                }
                                Spacer()
                            }
                            ZStack(alignment: .topLeading) {
                                if area.notes.isEmpty {
                                    Text("Notes about this area…").font(.blBody).foregroundColor(Theme.textFaint)
                                        .padding(.horizontal, 6).padding(.vertical, 10)
                                }
                                TextEditor(text: $area.notes)
                                    .font(.blBody).foregroundColor(Theme.textBody)
                                    .frame(height: 86)
                                    .padding(4)
                            }
                            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bgSecondary))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
                        }
                    }

                    // build screens grid
                    Text("Build Screens").font(.blHeadline).foregroundColor(Theme.textTitle)
                    LazyVGrid(columns: cols, spacing: 12) {
                        FeatureTile(num: "01", title: "Dimensions", icon: "ruler.fill", color: Theme.primary) {
                            AreaDimensionScreen(area: $area)
                        }
                        FeatureTile(num: "02", title: "Photo Markup", icon: "photo.fill", color: Theme.water) {
                            AreaPhotoMarkupScreen(area: $area)
                        }
                        FeatureTile(num: "08", title: "Edge Restraints", icon: "square.dashed", color: Theme.action) {
                            EdgeRestraintsScreen(area: $area)
                        }
                        FeatureTile(num: "09", title: "Compaction", icon: "square.stack.3d.up.fill", color: Theme.primary) {
                            CompactionScreen(area: $area)
                        }
                        FeatureTile(num: "10", title: "Cuts & Borders", icon: "scissors", color: Theme.stoneDeep) {
                            CutsBordersScreen(area: $area)
                        }
                        FeatureTile(num: "14", title: "Layout Board", icon: "rectangle.grid.2x2.fill", color: Theme.primary) {
                            LayoutBoardScreen(area: $area)
                        }
                        FeatureTile(num: "15", title: "Build Sequence", icon: "list.number", color: Theme.secondary) {
                            BuildSequenceScreen(area: $area)
                        }
                        FeatureTile(num: "16", title: "Defect Note", icon: "exclamationmark.triangle.fill", color: Theme.defect) {
                            DefectNoteScreen(area: $area)
                        }
                        FeatureTile(num: "18", title: "Approval Signoff", icon: "checkmark.seal.fill", color: Theme.ok) {
                            ApprovalSignoffScreen(area: $area)
                        }
                    }

                    // quick tab jumps
                    Text("Open in tabs").font(.blHeadline).foregroundColor(Theme.textTitle)
                    HStack(spacing: 10) {
                        TabJump(title: "Pattern", icon: "square.grid.3x3.fill") { jump(.pattern) }
                        TabJump(title: "Sub-base", icon: "square.stack.3d.up.fill") { jump(.subbase) }
                        TabJump(title: "Falls", icon: "drop.fill") { jump(.falls) }
                        TabJump(title: "Reports", icon: "doc.text.fill") { jump(.reports) }
                    }

                    // actions
                    VStack(spacing: 10) {
                        ActionButton(title: "Update Area", icon: "checkmark.circle.fill") {
                            vm.updateArea(area); Haptics.success(); toast = "Area updated"
                        }
                        HStack(spacing: 10) {
                            SecondaryButton(title: "Duplicate Area", icon: "doc.on.doc") {
                                vm.duplicateArea(area); toast = "Area duplicated"
                            }
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(18).padding(.bottom, 36)
            }
        }
        .navigationBarTitle("Area Detail", displayMode: .inline)
        .sheet(isPresented: $showPhoto) { PhotoSourceSheet(imageData: $area.coverImage) }
        .toast($toast)
    }

    private func jump(_ t: AppTab) {
        vm.selectedAreaID = area.id
        nav.go(t)
    }
}

struct DetailStat: View {
    let label: String, value: String, icon: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.bl(12, .bold)).foregroundColor(Theme.primary).frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.bl(10, .medium)).foregroundColor(Theme.textMuted)
                Text(value).font(.bl(14, .bold)).foregroundColor(Theme.textTitle)
            }
        }
    }
}

struct FeatureTile<Destination: View>: View {
    let num: String, title: String, icon: String, color: Color
    let destination: Destination
    init(num: String, title: String, icon: String, color: Color,
         @ViewBuilder destination: () -> Destination) {
        self.num = num; self.title = title; self.icon = icon; self.color = color
        self.destination = destination()
    }
    var body: some View {
        NavigationLink(destination: destination) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10).fill(color.opacity(0.15)).frame(width: 38, height: 38)
                        Image(systemName: icon).font(.bl(17, .bold)).foregroundColor(color)
                    }
                    Spacer()
                    Text(num).font(.bl(12, .heavy)).foregroundColor(Theme.textFaint)
                }
                Text(title).font(.bl(15, .bold)).foregroundColor(Theme.textTitle)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct TabJump: View {
    let title: String, icon: String
    let action: () -> Void
    var body: some View {
        Button(action: { Haptics.tap(); action() }) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.bl(17, .bold)).foregroundColor(Theme.primary)
                Text(title).font(.bl(11, .semibold)).foregroundColor(Theme.textBody)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.primary.opacity(0.10)))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - 01 Area Dimension Capture

struct AreaDimensionScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @Binding var area: Area
    @State private var toast: String?

    var body: some View {
        FunctionalScreen(title: "Area Dimension", subtitle: "Enter the area size and use.",
                         icon: "ruler.fill") {
            BLCard {
                VStack(spacing: 10) {
                    ZStack {
                        PaverFieldView(pattern: area.pattern, cell: 12, reveal: 1)
                            .frame(height: 150).clipShape(RoundedRectangle(cornerRadius: 12))
                        EdgeFrameView(on: true).padding(4)
                        VStack {
                            Text("\(vm.len(area.length))").font(.bl(11, .bold)).foregroundColor(.white)
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Capsule().fill(Color.black.opacity(0.45)))
                            Spacer()
                        }.padding(.top, 8)
                    }
                }
            }
            BLTextField(title: "Project / Area", placeholder: "Area name", text: $area.title, icon: "textformat")
            HStack(spacing: 12) {
                BLNumberField(title: "Length", value: $area.length, unit: vm.units.lengthUnit, icon: "arrow.left.and.right")
                BLNumberField(title: "Width", value: $area.width, unit: vm.units.lengthUnit, icon: "arrow.up.and.down")
            }
            EnumChips(title: "Use Type", selection: $area.useType)
            EnumChips(title: "Shape", selection: $area.shape, accent: Theme.secondary)
            BLSlider(title: "Tolerance", value: $area.tolerance, range: 0...15, step: 1, unit: "%", accent: Theme.secondary)
            ResultBanner(title: "Validated paved area",
                         value: vm.areaStr(vm.result(for: area).areaM2),
                         color: Theme.primary, icon: "checkmark.seal.fill")

            ScreenActions(setTitle: "Lock Area", keepTitle: "Keep Measure",
                          nextTitle: "Open Paver & Pattern", nextIcon: "square.grid.3x3.fill",
                          onSet: {
                            if area.status == .planning { area.status = .inProgress }
                            area.digDepth = max(area.digDepth, area.useType.defaultDigDepth)
                            vm.updateArea(area); Haptics.success(); toast = "Area locked"
                          },
                          onKeep: { vm.updateArea(area); toast = "Measurements kept" },
                          onClear: { area.length = 0; area.width = 0; area.tolerance = 5; toast = "Fields cleared" },
                          onNext: { vm.selectedAreaID = area.id; nav.go(.pattern) })
        }
        .toast($toast)
    }
}

// MARK: - 02 Area Photo Markup

struct AreaPhotoMarkupScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @Binding var area: Area
    @State private var draft = PhotoMarkup()
    @State private var showPhoto = false
    @State private var toast: String?

    var body: some View {
        FunctionalScreen(title: "Photo Markup", subtitle: "Mark slope, walls and drains.",
                         icon: "photo.fill", hot: false) {
            BLCard {
                VStack(alignment: .leading, spacing: 12) {
                    Button { showPhoto = true } label: {
                        HStack(spacing: 12) {
                            PhotoThumb(data: draft.imageData, size: 70)
                            Text(draft.imageData == nil ? "Add Photo" : "Change Photo")
                                .font(.blCallout).foregroundColor(Theme.primary)
                            Spacer()
                        }
                    }
                    ChipPicker(title: "Mark Area", options: PhotoMarkup.markTypes, selection: $draft.markType)
                    BLSlider(title: "Severity", value: severityBinding, range: 1...5, step: 1, accent: Theme.action)
                    BLTextField(title: "Caption", placeholder: "e.g. Slope away from garage",
                                text: $draft.caption, icon: "text.bubble")
                }
            }

            ScreenActions(setTitle: "Pin Markup", keepTitle: "Keep Markup",
                          nextTitle: "Open Paver & Pattern", nextIcon: "square.grid.3x3.fill",
                          onSet: { pin() },
                          onKeep: { pin() },
                          onClear: { draft = PhotoMarkup(); toast = "Fields cleared" },
                          onNext: { vm.selectedAreaID = area.id; nav.go(.pattern) })

            if !area.markups.isEmpty {
                Text("Markups (\(area.markups.count))").font(.blHeadline).foregroundColor(Theme.textTitle)
                ForEach(area.markups) { m in
                    MarkupRow(markup: m) { delete(m) }
                }
            }
        }
        .sheet(isPresented: $showPhoto) { PhotoSourceSheet(imageData: $draft.imageData) }
        .toast($toast)
    }

    private var severityBinding: Binding<Double> {
        Binding(get: { Double(draft.severity) }, set: { draft.severity = Int($0) })
    }
    private func pin() {
        area.markups.insert(draft, at: 0)
        vm.updateArea(area)
        draft = PhotoMarkup()
        Haptics.success(); toast = "Markup pinned"
    }
    private func delete(_ m: PhotoMarkup) {
        area.markups.removeAll { $0.id == m.id }; vm.updateArea(area)
    }
}

struct MarkupRow: View {
    let markup: PhotoMarkup
    let onDelete: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            PhotoThumb(data: markup.imageData, size: 54)
            VStack(alignment: .leading, spacing: 3) {
                Text(markup.markType).font(.blCallout).foregroundColor(Theme.textTitle)
                if !markup.caption.isEmpty {
                    Text(markup.caption).font(.blCaption).foregroundColor(Theme.textMuted).lineLimit(2)
                }
                SeverityDots(level: markup.severity)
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

struct SeverityDots: View {
    let level: Int
    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...5, id: \.self) { i in
                Circle().fill(i <= level ? sevColor : Theme.border).frame(width: 7, height: 7)
            }
        }
    }
    private var sevColor: Color {
        level >= 4 ? Theme.defect : (level >= 3 ? Theme.secondary : Theme.ok)
    }
}

// MARK: - 08 Edge Restraints

struct EdgeRestraintsScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @Binding var area: Area
    @State private var toast: String?
    private let edgeTypes = ["Concrete Haunch", "Plastic", "Kerb", "Steel"]

    var body: some View {
        let r = vm.result(for: area)
        return FunctionalScreen(title: "Edge Restraints", subtitle: "Lock the edges so paving can't spread.",
                         icon: "square.dashed", hot: false) {
            BLCard {
                ZStack {
                    PaverFieldView(pattern: area.pattern, cell: 11, reveal: 1)
                        .frame(height: 150).clipShape(RoundedRectangle(cornerRadius: 12))
                    EdgeFrameView(on: area.haunching || area.kerb).padding(4)
                }
            }
            ChipPicker(title: "Edge Type", options: edgeTypes, selection: $area.edgeType, accent: Theme.action)
            BLToggle(title: "Concrete haunching", subtitle: "Bed edges in concrete around the perimeter",
                     icon: "cube.fill", isOn: $area.haunching)
            BLToggle(title: "Kerb / upstand", subtitle: "Raised kerb on one or more sides",
                     icon: "rectangle.fill", isOn: $area.kerb)
            ResultBanner(title: "Perimeter to restrain", value: vm.len(r.perimeterM),
                         color: Theme.action, icon: "square.dashed")

            ActionButton(title: "Set Edges", icon: "checkmark.circle.fill") {
                vm.updateArea(area); Haptics.success(); toast = "Edges set"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep Edges", icon: "tray.and.arrow.down.fill") {
                    vm.updateArea(area); toast = "Edges kept"
                }
                GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                    area.edgeType = "Concrete Haunch"; area.haunching = true; area.kerb = false; toast = "Fields cleared"
                }
            }
            NavLinkButton(title: "Open Compaction", icon: "square.stack.3d.up.fill") {
                CompactionScreen(area: $area)
            }
        }
        .toast($toast)
    }
}

// MARK: - 09 Compaction

struct CompactionScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @Binding var area: Area
    @State private var toast: String?

    var body: some View {
        FunctionalScreen(title: "Compaction", subtitle: "Compact in layers, settle the pavers.",
                         icon: "square.stack.3d.up.fill") {
            BLCard {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Layered build-up", icon: "square.stack.3d.up.fill")
                    CrossSectionView(area: area).frame(height: 150)
                }
            }
            BLSlider(title: "Layer lift thickness", value: $area.layerLifts, range: 50...150, step: 5,
                     unit: "mm", accent: Theme.primary)
            BLToggle(title: "Plate compactor", subtitle: "Vibrating plate for the sub-base",
                     icon: "square.grid.3x3.fill", isOn: $area.plateCompactor)
            BLToggle(title: "Settle pavers", subtitle: "Vibrate pavers into the bedding",
                     icon: "arrow.down.circle.fill", isOn: $area.settlePavers)
            BLToggle(title: "Base compaction verified", subtitle: "Unlocks paver laying in the sequence",
                     icon: "checkmark.seal.fill", isOn: $area.compactionChecked)

            let lifts = max(1, Int(ceil(area.subBaseThickness / max(area.layerLifts, 1))))
            ResultBanner(title: "Sub-base compaction", value: "\(lifts) layer(s) × \(Int(area.layerLifts)) mm",
                         color: area.compactionChecked ? Theme.ok : Theme.warn,
                         icon: area.compactionChecked ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")

            ActionButton(title: "Set Compaction", icon: "checkmark.circle.fill") {
                vm.updateArea(area); Haptics.success(); toast = "Compaction set"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep", icon: "tray.and.arrow.down.fill") { vm.updateArea(area); toast = "Kept" }
                GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                    area.layerLifts = 75; area.plateCompactor = true; area.settlePavers = false; area.compactionChecked = false; toast = "Fields cleared"
                }
            }
            NavLinkButton(title: "Open Cuts & Borders", icon: "scissors") { CutsBordersScreen(area: $area) }
        }
        .toast($toast)
    }
}

// MARK: - 10 Cuts & Borders

struct CutsBordersScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @Binding var area: Area
    @State private var toast: String?
    private let borderTypes = ["Soldier Course", "Stretcher", "None"]

    var body: some View {
        let r = vm.result(for: area)
        return FunctionalScreen(title: "Cuts & Borders", subtitle: "Plan edge cuts and a border course.",
                         icon: "scissors") {
            BLCard {
                ZStack {
                    PaverFieldView(pattern: area.pattern, cell: 11, reveal: 1, showCuts: true)
                        .frame(height: 150).clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            ResultBanner(title: "Estimated cut pavers", value: "\(r.cutPavers) pcs",
                         color: Theme.action, icon: "scissors")
            ChipPicker(title: "Border Type", options: borderTypes, selection: $area.borderType, accent: Theme.action)
            BLSlider(title: "Border width", value: $area.borderWidth, range: 100...450, step: 10,
                     unit: "mm", accent: Theme.secondary)
            HStack {
                Text("Pattern").font(.blCaption).foregroundColor(Theme.textMuted)
                Spacer()
                Text(area.pattern.rawValue).font(.blCallout).foregroundColor(Theme.primary)
            }

            ActionButton(title: "Set Borders", icon: "checkmark.circle.fill") {
                area.cutPavers = r.cutPavers; vm.updateArea(area); Haptics.success(); toast = "Borders set"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep", icon: "tray.and.arrow.down.fill") { vm.updateArea(area); toast = "Kept" }
                GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                    area.borderType = "Soldier Course"; area.borderWidth = 200; toast = "Fields cleared"
                }
            }
            ActionButton(title: "Open Joint & Finish", icon: "paintbrush.fill") {
                vm.selectedAreaID = area.id; nav.go(.reports)
            }
        }
        .toast($toast)
    }
}

// MARK: - 14 Layout Board

struct LayoutBoardScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @Binding var area: Area
    @State private var showPattern = true
    @State private var showSlope = true
    @State private var showEdges = true
    @State private var showDrains = true
    @State private var snap = true
    @State private var canvas = "Medium"
    @State private var toast: String?

    private var canvasHeight: CGFloat { canvas == "Small" ? 180 : (canvas == "Large" ? 320 : 240) }

    var body: some View {
        FunctionalScreen(title: "Layout Board", subtitle: "See the whole paved area in one plan.",
                         icon: "rectangle.grid.2x2.fill") {
            BLCard {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(Theme.bgSecondary)
                    if showPattern {
                        PaverFieldView(pattern: area.pattern, cell: 12, reveal: 1, showCuts: showEdges)
                            .padding(8).clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    if showEdges { EdgeFrameView(on: true).padding(6) }
                    if showSlope { SlopeArrowView(fallPerMetre: area.fallPerMetre).padding(20) }
                    if showDrains && (area.channelDrain || area.soakaway) {
                        VStack {
                            Spacer()
                            HStack(spacing: 6) {
                                Image(systemName: "drop.fill").foregroundColor(Theme.water)
                                Text(area.channelDrain ? "Channel drain" : "Soakaway")
                                    .font(.bl(10, .bold)).foregroundColor(.white)
                            }
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Capsule().fill(Theme.water.opacity(0.85)))
                            .padding(.bottom, 10)
                        }
                    }
                }
                .frame(height: canvasHeight)
            }
            ChipPicker(title: "Canvas Size", options: ["Small", "Medium", "Large"], selection: $canvas, accent: Theme.secondary)
            BLToggle(title: "Pattern", icon: "square.grid.3x3.fill", isOn: $showPattern)
            BLToggle(title: "Edge restraints", icon: "square.dashed", isOn: $showEdges)
            BLToggle(title: "Slope arrow", icon: "arrow.down.right", isOn: $showSlope)
            BLToggle(title: "Drainage", icon: "drop.fill", isOn: $showDrains)
            BLToggle(title: "Snap to grid", icon: "square.grid.2x2", isOn: $snap)

            ActionButton(title: "Place Items", icon: "checkmark.circle.fill") {
                Haptics.success(); toast = "Layout placed"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep Layout", icon: "tray.and.arrow.down.fill") { toast = "Layout kept" }
                GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                    showPattern = true; showSlope = true; showEdges = true; showDrains = true; snap = true; canvas = "Medium"; toast = "Reset"
                }
            }
            NavLinkButton(title: "Open Build Sequence", icon: "list.number") { BuildSequenceScreen(area: $area) }
        }
        .toast($toast)
    }
}

// MARK: - 15 Build Sequence

struct BuildSequenceScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @Binding var area: Area
    @State private var toast: String?

    /// "Lay pavers" stays locked until "Compact base" is done.
    private func isLocked(_ index: Int) -> Bool {
        let name = area.steps[index].name.lowercased()
        guard name.contains("lay pavers") else { return false }
        if let compactIdx = area.steps.firstIndex(where: { $0.name.lowercased().contains("compact base") }) {
            return !area.steps[compactIdx].done
        }
        return false
    }

    var body: some View {
        FunctionalScreen(title: "Build Sequence", subtitle: "Build in order — compact before laying.",
                         icon: "list.number") {
            BLCard {
                VStack(spacing: 0) {
                    ForEach(Array(area.steps.enumerated()), id: \.element.id) { idx, step in
                        let locked = isLocked(idx)
                        Button(action: {
                            guard !locked else { Haptics.warning(); toast = "Compact the base first"; return }
                            Haptics.tap(); area.steps[idx].done.toggle(); vm.updateArea(area)
                        }) {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(step.done ? Theme.ok : Theme.bgSecondary).frame(width: 30, height: 30)
                                    Image(systemName: locked ? "lock.fill" : (step.done ? "checkmark" : "circle"))
                                        .font(.bl(13, .bold))
                                        .foregroundColor(step.done ? .white : (locked ? Theme.warn : Theme.textFaint))
                                }
                                Text(step.name).font(.blCallout)
                                    .foregroundColor(locked ? Theme.textFaint : Theme.textBody)
                                Spacer()
                                Text("\(idx + 1)").font(.bl(12, .bold)).foregroundColor(Theme.textFaint)
                            }
                            .padding(.vertical, 9)
                        }
                        .buttonStyle(PlainButtonStyle())
                        if idx < area.steps.count - 1 { Divider().background(Theme.divider) }
                    }
                }
            }
            let done = area.steps.filter { $0.done }.count
            ResultBanner(title: "Progress", value: "\(done)/\(area.steps.count) steps complete",
                         color: done == area.steps.count ? Theme.ok : Theme.primary,
                         icon: "checkmark.circle.fill")

            ActionButton(title: "Set Sequence", icon: "checkmark.circle.fill") {
                vm.updateArea(area); Haptics.success(); toast = "Sequence saved"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep", icon: "tray.and.arrow.down.fill") { vm.updateArea(area); toast = "Kept" }
                GhostButton(title: "Reset", icon: "arrow.counterclockwise", color: Theme.defect) {
                    area.steps = Area.defaultSteps(); vm.updateArea(area); toast = "Sequence reset"
                }
            }
            NavLinkButton(title: "Open Defect Note", icon: "exclamationmark.triangle.fill", color: Theme.defect) {
                DefectNoteScreen(area: $area)
            }
        }
        .toast($toast)
    }
}

// MARK: - 16 Defect & Settlement Note

struct DefectNoteScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.presentationMode) private var presentationMode
    @Binding var area: Area
    @State private var draft = DefectNote()
    @State private var showPhoto = false
    @State private var toast: String?

    var body: some View {
        FunctionalScreen(title: "Defect Note", subtitle: "Log sinking, ponding and rocking pavers.",
                         icon: "exclamationmark.triangle.fill") {
            BLCard {
                VStack(alignment: .leading, spacing: 12) {
                    Button { showPhoto = true } label: {
                        HStack(spacing: 12) {
                            PhotoThumb(data: draft.imageData, size: 70)
                            Text(draft.imageData == nil ? "Add Photo" : "Change Photo")
                                .font(.blCallout).foregroundColor(Theme.primary)
                            Spacer()
                        }
                    }
                    ChipPicker(title: "Issue Type", options: DefectNote.issueTypes, selection: $draft.issueType, accent: Theme.defect)
                    BLSlider(title: "Severity", value: severityBinding, range: 1...5, step: 1, accent: Theme.defect)
                    BLTextField(title: "Fix Action", placeholder: "e.g. Lift, re-bed, re-compact",
                                text: $draft.fixAction, icon: "wrench.and.screwdriver.fill")
                    BLTextField(title: "Caption", placeholder: "Where / what", text: $draft.caption, icon: "text.bubble")
                }
            }

            ActionButton(title: "Pin Issue", icon: "mappin.circle.fill") { pin() }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep Note", icon: "tray.and.arrow.down.fill") { pin() }
                GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) { draft = DefectNote(); toast = "Fields cleared" }
            }
            GhostButton(title: "Back to Area Detail", icon: "chevron.left", color: Theme.primary) {
                presentationMode.wrappedValue.dismiss()
            }

            if !area.defects.isEmpty {
                Text("Logged defects (\(area.defects.count))").font(.blHeadline).foregroundColor(Theme.textTitle)
                ForEach(area.defects) { d in
                    DefectRow(defect: d) { delete(d) }
                }
            }
        }
        .sheet(isPresented: $showPhoto) { PhotoSourceSheet(imageData: $draft.imageData) }
        .toast($toast)
    }

    private var severityBinding: Binding<Double> {
        Binding(get: { Double(draft.severity) }, set: { draft.severity = Int($0) })
    }
    private func pin() {
        area.defects.insert(draft, at: 0)
        if draft.severity >= 4 { area.status = .defect }
        vm.updateArea(area)
        draft = DefectNote()
        Haptics.warning(); toast = "Issue pinned"
    }
    private func delete(_ d: DefectNote) {
        area.defects.removeAll { $0.id == d.id }; vm.updateArea(area)
    }
}

struct DefectRow: View {
    let defect: DefectNote
    let onDelete: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            PhotoThumb(data: defect.imageData, size: 54)
            VStack(alignment: .leading, spacing: 3) {
                Text(defect.issueType).font(.blCallout).foregroundColor(Theme.textTitle)
                if !defect.fixAction.isEmpty {
                    Text(defect.fixAction).font(.blCaption).foregroundColor(Theme.textMuted).lineLimit(2)
                }
                SeverityDots(level: defect.severity)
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

// MARK: - 18 Approval Signoff

struct ApprovalSignoffScreen: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator
    @Binding var area: Area
    @State private var toast: String?

    var body: some View {
        FunctionalScreen(title: "Approval Signoff", subtitle: "Review the evidence, record a decision.",
                         icon: "checkmark.seal.fill") {
            BLCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Evidence", icon: "photo.on.rectangle")
                    HStack(spacing: 10) {
                        PhotoThumb(data: area.coverImage, size: 60)
                        ForEach(area.markups.prefix(3)) { m in PhotoThumb(data: m.imageData, size: 60) }
                        Spacer()
                    }
                    Text("Readiness \(Int(vm.result(for: area).readiness * 100))% • \(area.defects.count) defect(s)")
                        .font(.blCaption).foregroundColor(Theme.textMuted)
                }
            }
            BLTextField(title: "Reviewer", placeholder: "Name", text: $area.signoff.reviewer, icon: "person.fill")
            ChipPicker(title: "Decision", options: Signoff.decisions, selection: $area.signoff.decision, accent: Theme.primary)
            BLTextField(title: "Comment", placeholder: "Notes for the record", text: $area.signoff.comment, icon: "text.bubble")
            VStack(alignment: .leading, spacing: 8) {
                Text("Signature").font(.blCaption).foregroundColor(Theme.textMuted)
                SignatureCanvas(pngData: $area.signoff.signature)
            }

            ActionButton(title: "Approve Area", icon: "checkmark.seal.fill") {
                area.signoff.date = Date()
                if area.signoff.decision == "Approved" { area.status = .done }
                else if area.signoff.decision == "Rejected" { area.status = .defect }
                vm.updateArea(area); Haptics.success(); toast = "Signoff recorded"
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "Keep Signoff", icon: "tray.and.arrow.down.fill") {
                    area.signoff.date = Date(); vm.updateArea(area); toast = "Signoff kept"
                }
                GhostButton(title: "Clear", icon: "xmark", color: Theme.defect) {
                    area.signoff = Signoff(); toast = "Cleared"
                }
            }
            ActionButton(title: "Open Reports", icon: "doc.text.fill") {
                vm.selectedAreaID = area.id; nav.go(.reports)
            }
        }
        .toast($toast)
    }
}

// MARK: - Functional screen scaffold (scroll + title + content)

struct FunctionalScreen<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var icon: String = "square.grid.2x2.fill"
    var hot: Bool = false
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    ScreenTitleBar(title: title, subtitle: subtitle, icon: icon, hot: hot)
                    content
                }
                .padding(18).padding(.bottom, 40)
            }
        }
        .navigationBarTitle(title, displayMode: .inline)
    }
}
