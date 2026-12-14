// BeaconModeView.swift (iPhone, mode Balise)
// Habillage : maquettes Stitch 04 (balise en attente) et 05 (balise active).
// Le QR code contient la clé K_balise : il n'est affiché qu'à la demande, 60 s au plus, avec un avertissement.

import os
import SwiftUI
import RobAirKit

struct BeaconModeView: View {
    @StateObject private var model = BeaconModel()
    @AppStorage("robair.mode") private var modeRaw = ""
    @State private var showCode = false
    @State private var confirmRegenerate = false

    private var linked: Bool { model.connectedCount > 0 }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground(mood: linked ? .protected : .calm)
                ScrollView {
                    VStack(spacing: Theme.space6) {
                        StatusPill(text: linked ? "Capteur relié" : "En attente du capteur",
                                   color: linked ? Theme.success : Theme.warning)
                            .padding(.top, Theme.space2)
                        // Maquettes 04 (en attente) / 05 (active).
                        VStack(spacing: Theme.space3) {
                            HeroIcon(systemImage: "dot.radiowaves.left.and.right",
                                     tint: linked ? Theme.success : Theme.primary, size: 132)
                                .symbolEffect(.variableColor.iterative, isActive: linked)
                            Text("Balise active").font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
                            Text("Gardez ce téléphone sur vous, app ouverte. Si le capteur s'éloigne, il passe en alerte.")
                                .font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
                                .multilineTextAlignment(.center)
                            if let last = model.lastAnswer {
                                Text("Dernier contact : \(last.formatted(date: .omitted, time: .standard))")
                                    .font(Theme.bodySmall).foregroundStyle(Theme.outline)
                            }
                        }

                        pairingCard

                        VStack(spacing: Theme.space3) {
                            BigButton("Changer le rôle de cet iPhone", systemImage: "arrow.left.arrow.right", kind: .secondary) {
                                model.stop()
                                modeRaw = ""
                            }
                            BigButton("Générer une nouvelle clé", systemImage: "arrow.triangle.2.circlepath", kind: .destructive) {
                                confirmRegenerate = true
                            }
                        }
                        .glassGroup()
                    }
                    .padding(.horizontal, Theme.space6)
                    .padding(.bottom, Theme.space6)
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Balise")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.light)
        .onAppear { model.start() }
        .confirmationDialog("Nouvelle clé : le capteur devra scanner le nouveau QR code.",
                            isPresented: $confirmRegenerate, titleVisibility: .visible) {
            Button("Générer", role: .destructive) { model.regenerate() }
        }
    }

    private var pairingCard: some View {
        VStack(spacing: Theme.space4) {
            if showCode {
                Text("Scannez ce code depuis le Capteur").font(Theme.headlineSmall).foregroundStyle(Theme.onSurface)
                QRCodeImage(text: model.qrText)
                    .frame(width: 230, height: 230)
                    .padding(Theme.space3)
                    .background(.white, in: RoundedRectangle(cornerRadius: Theme.radiusField, style: .continuous))
                WarningNote(text: "Ce QR code contient la clé secrète de la balise : ne le montrez qu'au capteur.")
                BigButton("Masquer", systemImage: "eye.slash", kind: .secondary) { showCode = false }
            } else {
                Label("Lier au Capteur", systemImage: "qrcode")
                    .font(Theme.headlineMedium).foregroundStyle(Theme.onSurface)
                Text("Affichez le QR code, puis scannez-le avec l'iPhone à protéger.")
                    .font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                    .multilineTextAlignment(.center)
                BigButton("Afficher le QR code", systemImage: "qrcode") {
                    showCode = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 60) { showCode = false }
                }
            }
        }
        .padding(Theme.space6)
        .frame(maxWidth: .infinity)
        .glassCard(cornerRadius: Theme.radiusHero)
    }
}
