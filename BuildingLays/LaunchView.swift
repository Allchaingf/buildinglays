//
//  LaunchView.swift
//  BuildingLays
//
//  Thematic splash: a paved area lays itself in herringbone, bright-orange edge
//  restraints rise around the border, and a blue slope arrow shows the fall.
//  Three simultaneously animated layers; all loops stop cleanly on disappear.
//

import SwiftUI

struct LaunchView: View {
    var onFinished: () -> Void

    // animation state
    @State private var isVisible = true
    @State private var bgShift = false        // layer 1: background glow drift (loop)
    @State private var reveal: Double = 0      // layer 2: pavers run out
    @State private var edgesUp = false         // layer 2: restraints rise (loop pulse)
    @State private var logoIn = false          // layer 3: logo/title entrance
    @State private var arrowIn = false
    @State private var exiting = false

    var body: some View {
        ZStack {
            // ---- Layer 1: shifting light background ----
            Theme.skyGradient.ignoresSafeArea()
            RadialGradient(gradient: Gradient(colors: [Theme.blueGlow, .clear]),
                           center: .center, startRadius: 5, endRadius: 360)
                .scaleEffect(bgShift ? 1.15 : 0.8)
                .offset(y: bgShift ? -30 : 30)
                .opacity(0.9)
                .ignoresSafeArea()

            VStack(spacing: 26) {
                Spacer()

                // ---- Layer 2: the laying area ----
                ZStack {
                    RoundedRectangle(cornerRadius: 22)
                        .fill(Theme.card)
                        .shadow(color: Theme.shadow, radius: 18, x: 0, y: 12)

                    PaverFieldView(pattern: .herringbone, cell: 14, reveal: reveal)
                        .padding(12)
                        .clipShape(RoundedRectangle(cornerRadius: 18))

                    // orange edge restraints rising around the border
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Theme.restraint, lineWidth: 6)
                        .padding(9)
                        .scaleEffect(edgesUp ? 1 : 1.04)
                        .opacity(edgesUp ? 1 : 0)
                        .shadow(color: Theme.orangeGlow, radius: edgesUp ? 10 : 0)

                    // slope arrow
                    SlopeArrowView(fallPerMetre: 15)
                        .padding(26)
                        .opacity(arrowIn ? 1 : 0)
                }
                .frame(width: 250, height: 250)
                .scaleEffect(exiting ? 1.35 : 1)
                .opacity(exiting ? 0 : 1)

                // ---- Layer 3: logo + title ----
                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13).fill(Theme.actionGradient)
                                .frame(width: 46, height: 46)
                                .shadow(color: Theme.orangeGlow, radius: 8, y: 4)
                            Image(systemName: "square.grid.3x3.fill")
                                .font(.bl(22, .bold)).foregroundColor(.white)
                        }
                        Text("Building Lays")
                            .font(.bl(30, .heavy)).foregroundColor(Theme.textTitle)
                    }
                    Text("Lay it solid, drain it right.")
                        .font(.blCallout).foregroundColor(Theme.textMuted)
                }
                .scaleEffect(logoIn ? 1 : 0.6)
                .opacity(logoIn ? (exiting ? 0 : 1) : 0)

                Spacer()
            }
            .padding()
        }
        .onAppear(perform: runSequence)
        .onDisappear {
            // stop every loop and reset, so nothing leaks into the main app
            isVisible = false
            bgShift = false; edgesUp = false; arrowIn = false; logoIn = false
        }
    }

    private func runSequence() {
        isVisible = true

        // Layer 1 — continuous background drift (loop)
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
            bgShift = true
        }

        // Phase 2 (0.3–1.4s) — pavers run out + edges rise (flat schedule, no nesting)
        withAnimation(.easeOut(duration: 1.1)) { reveal = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            guard isVisible else { return }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6).repeatForever(autoreverses: true)) {
                edgesUp = true
            }
            withAnimation(.easeIn(duration: 0.5)) { arrowIn = true }
        }

        // Phase 3 (1.4–2.2s) — logo entrance
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            guard isVisible else { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { logoIn = true }
        }

        // Phase 4 (2.5s) — designed exit, then hand off
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.55) {
            guard isVisible else { return }
            withAnimation(.easeIn(duration: 0.45)) { exiting = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            onFinished()
        }
    }
}
