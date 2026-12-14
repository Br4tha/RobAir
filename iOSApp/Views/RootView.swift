// RootView.swift (iPhone) : aiguillage du mode Capteur + écrans communs (choix du mode, masquage, QR).

import os
import SwiftUI
import CoreImage.CIFilterBuiltins
import RobAirKit

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        NavigationStack {
            Group {
                if model.centrale == nil {
                    PairingView()
                } else {
                    MainView()
                }
            }
            .navigationTitle("RobAir")
        }
        .preferredColorScheme(.light)
        // L'écran d'alerte est plein écran et opaque : impossible de revenir au contenu sans le lever.
        .fullScreenCover(isPresented: .constant(model.protection.isAlert)) {
            AlertView().environmentObject(model)
        }
        .sheet(isPresented: Binding(get: { model.pendingChallenge != nil && !model.protection.isAlert },
                                    set: { if !$0 { model.declineChallenge() } })) {
            ChallengeView().environmentObject(model)
        }
        .alert("Attention", isPresented: Binding(get: { model.errorMessage != nil },
                                                 set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

struct ModeChoiceView: View {
    let choose: (AppMode) -> Void

    var body: some View {
        ZStack {
            AmbientBackground()
            ScrollView {
                VStack(spacing: Theme.space6) {
                    VStack(spacing: Theme.space2) {
                        HeroIcon(systemImage: "lock.shield", size: 88)
                            .padding(.bottom, Theme.space3)
                        Text("RobAir").font(Theme.display).foregroundStyle(Theme.onSurface)
                        Text("Quel rôle joue cet iPhone ?")
                            .font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
                    }
                    .padding(.top, 48)

                    VStack(spacing: Theme.space4) {
                        RoleCard(title: "Capteur", subtitle: "Le téléphone à protéger",
                                 systemImage: "iphone.gen3", tint: Theme.primary) { choose(.capteur) }
                        RoleCard(title: "Balise", subtitle: "Le téléphone que je garde sur moi",
                                 systemImage: "dot.radiowaves.left.and.right", tint: Theme.onSurfaceVariant) { choose(.balise) }
                    }
                    .glassGroup()
                    .padding(.top, Theme.space6)
                }
                .padding(.horizontal, Theme.space6)
                .padding(.bottom, Theme.space6)
            }
        }
        .preferredColorScheme(.light)
    }
}

/// Grande carte de verre cliquable pour choisir le rôle (maquette 01).
private struct RoleCard: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.space4) {
                Image(systemName: systemImage)
                    .font(.system(size: 26, weight: .regular))
                    .foregroundStyle(tint)
                    .frame(width: 56, height: 56)
                    .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.headlineMedium).foregroundStyle(Theme.onSurface)
                    Text(subtitle).font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: Theme.space2)
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.outline)
            }
            .padding(Theme.space6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .glassCard(cornerRadius: Theme.radiusHero)
        }
        .buttonStyle(.plain)
    }
}

struct PrivacyCover: View {
    var body: some View {
        ZStack {
            AmbientBackground()
            VStack(spacing: Theme.space4) {
                HeroIcon(systemImage: "lock.shield", size: 96)
                Text("RobAir").font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
            }
        }
        .ignoresSafeArea()
    }
}

/// Affiche un texte en QR code (généré localement par CoreImage, aucune image conservée).
struct QRCodeImage: View {
    let text: String

    var body: some View {
        if let image = Self.render(text) {
            Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
        } else {
            Text("QR code indisponible").foregroundStyle(.secondary)
        }
    }

    static func render(_ text: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)),
              let cg = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}
