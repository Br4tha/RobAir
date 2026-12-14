// PairingView.swift (iPhone, Capteur) : scan du QR code du Mac, puis empreinte courte à comparer (§3.2).
// Habillage : maquettes Stitch 02 (appairage) et 03 (empreinte).

import os
import SwiftUI

struct PairingView: View {
    @EnvironmentObject private var model: AppModel
    @State private var scanning = false
    @AppStorage("robair.mode") private var modeRaw = ""

    var body: some View {
        ZStack {
            AmbientBackground()
            ScrollView {
                VStack(spacing: Theme.space6) {
                    switch model.pairingPhase {
                    case .idle:
                        idleContent
                    case .waitingForMac(let fingerprint):
                        waitingContent(fingerprint)
                    case .failed(let message):
                        failedContent(message)
                    }
                }
                .padding(.horizontal, Theme.space6)
                .padding(.vertical, Theme.space4)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { modeRaw = "" } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("Changer de rôle")
                    }
                }
                    .disabled(model.pairingPhase != .idle)
            }
        }
        .sheet(isPresented: $scanning) {
            QRScannerView { code in
                scanning = false
                model.startPairing(qrCode: code)
            }
            .ignoresSafeArea()
        }
    }

    // Maquette 02 : appairage avec la centrale.
    private var idleContent: some View {
        VStack(spacing: Theme.space6) {
            HeroIcon(systemImage: "qrcode.viewfinder", size: 120).padding(.top, Theme.space6)
            VStack(spacing: Theme.space2) {
                Text("Appairer avec la centrale").font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
                    .multilineTextAlignment(.center)
                Text("Sur le Mac, cliquez sur « Appairer un iPhone », puis scannez le QR code affiché.")
                    .font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
                    .multilineTextAlignment(.center)
            }
            BigButton("Scanner le QR code du Mac", systemImage: "qrcode.viewfinder") { scanning = true }
                .padding(.top, Theme.space4)
        }
    }

    // Maquette 03 : même code à comparer sur les deux écrans.
    private func waitingContent(_ fingerprint: String) -> some View {
        VStack(spacing: Theme.space6) {
            HeroIcon(systemImage: "laptopcomputer", size: 96).padding(.top, Theme.space4)
            Text("Vérifiez que le Mac affiche le même code")
                .font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
                .multilineTextAlignment(.center)
            VStack(spacing: Theme.space4) {
                Text("Code à comparer").font(Theme.labelLarge).foregroundStyle(Theme.outline)
                    .textCase(.uppercase)
                CodeDigits(code: fingerprint, size: 38)
                    .minimumScaleFactor(0.6)
            }
            .padding(Theme.space6)
            .frame(maxWidth: .infinity)
            .glassCard()
            WarningNote(text: "Code différent ? Quelqu'un s'interpose : refusez sur le Mac.")
            HStack(spacing: Theme.space3) {
                ProgressView()
                Text("Confirmez sur le Mac…").font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
            }
            .padding(.top, Theme.space2)
        }
    }

    private func failedContent(_ message: String) -> some View {
        VStack(spacing: Theme.space6) {
            HeroIcon(systemImage: "xmark", tint: Theme.danger, size: 96).padding(.top, Theme.space6)
            Text("L'appairage n'a pas marché").font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
                .multilineTextAlignment(.center)
            Text(message).font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
                .multilineTextAlignment(.center)
            BigButton("Réessayer", systemImage: "arrow.clockwise") {
                model.resetPairingPhase()
                scanning = true
            }
        }
    }
}
