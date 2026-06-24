//
//  BuildingLaysApp.swift
//  BuildingLays
//
//  Entry point. Injects the app-wide ViewModel + Navigator and shows the
//  Splash → (first-launch) Onboarding → Main flow via RootView. No account,
//  no network — everything stays local on device.
//

import SwiftUI

@main
struct BuildingLaysApp: App {
    @StateObject private var vm = AppViewModel()
    @StateObject private var nav = Navigator()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(vm)
                .environmentObject(nav)
        }
    }
}
