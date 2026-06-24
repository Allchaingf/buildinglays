//
//  RootView.swift
//  BuildingLays
//
//  Entry coordinator: Splash → (first launch) Onboarding → Main app.
//  Also owns the custom blue tab bar and applies the persisted theme.
//

import SwiftUI

// MARK: - Tabs & navigation

enum AppTab: Int, CaseIterable {
    case areas, pattern, subbase, falls, reports
    var title: String {
        switch self {
        case .areas: return "Areas"; case .pattern: return "Pattern"
        case .subbase: return "Sub-base"; case .falls: return "Falls"; case .reports: return "Reports"
        }
    }
    var icon: String {
        switch self {
        case .areas: return "map.fill"
        case .pattern: return "square.grid.3x3.fill"
        case .subbase: return "square.stack.3d.up.fill"
        case .falls: return "drop.fill"
        case .reports: return "doc.text.fill"
        }
    }
}

/// Lets deep screens switch tabs (used by the "Open <next screen>" buttons).
final class Navigator: ObservableObject {
    @Published var tab: AppTab = .areas
    func go(_ t: AppTab) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { tab = t }
    }
}

// MARK: - Root

struct RootView: View {
    @EnvironmentObject var vm: AppViewModel
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var stage: Stage = .splash
    enum Stage { case splash, onboarding, main }

    var body: some View {
        ZStack {
            switch stage {
            case .splash:
                LaunchView {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        stage = hasCompletedOnboarding ? .main : .onboarding
                    }
                }
                .transition(.opacity)
            case .onboarding:
                OnboardingView {
                    hasCompletedOnboarding = true
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { stage = .main }
                }
                .transition(.opacity)
            case .main:
                MainTabView()
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(vm.themeMode.scheme)
        .onAppear { NotificationManager.shared.refreshStatus() }
    }
}

// MARK: - Main tab container

struct MainTabView: View {
    @EnvironmentObject var vm: AppViewModel
    @EnvironmentObject var nav: Navigator

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.bg.ignoresSafeArea()

            Group {
                switch nav.tab {
                case .areas:   AreasListView()
                case .pattern: PatternTabView()
                case .subbase: SubBaseTabView()
                case .falls:   FallsTabView()
                case .reports: ReportsTabView()
                }
            }
            .padding(.bottom, 64)

            tabBar
        }
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { t in
                let on = t == nav.tab
                Button {
                    Haptics.tap()
                    nav.go(t)
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            if on {
                                RoundedRectangle(cornerRadius: 10).fill(Theme.primary.opacity(0.15))
                                    .frame(width: 46, height: 32)
                            }
                            Image(systemName: t.icon)
                                .font(.bl(on ? 18 : 16, on ? .bold : .regular))
                                .foregroundColor(on ? Theme.primary : Theme.textFaint)
                        }
                        Text(t.title)
                            .font(.bl(10, on ? .bold : .medium))
                            .foregroundColor(on ? Theme.primary : Theme.textFaint)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 8).padding(.bottom, 2)
        .background(
            Theme.card
                .overlay(Rectangle().fill(Theme.divider).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
        .shadow(color: Theme.shadow, radius: 12, y: -3)
    }
}
