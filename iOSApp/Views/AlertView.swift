// AlertView.swift (iPhone, Capteur) : écran d'alerte plein écran et opaque (J1 §1.2, §2.1, §3.8).
// Fermer cet écran n'ouvre rien : le coffre exige K_vault, donc Face ID (J1 §4, ligne E).
// Sortie : Face ID du propriétaire, ou déverrouillage de secours signé par le Mac après 3 échecs.

import os
import SwiftUI
import RobAirKit

// Habillage : maquettes Stitch 08 (alerte) et 09 (secours).
struct AlertView: View {
    @EnvironmentObject private var model: AppModel
    @State private var scanningGrant = false

    private var trigger: TelemetryTrigger? {
        if case .alert(let reason) = model.protection { return reason }
        return nil
    }

    var body: some View {
        ZStack {
            AmbientBackground(mood: .danger)
            ScrollView {
                VStack(spacing: Theme.space6) {
                    header
                    actions
                    if model.emergencyAvailable {
                        emergencySection
                    }
                }
                .padding(.horizontal, Theme.space6)
                .padding(.vertical, Theme.space6)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.light)
        .interactiveDismissDisabled()
        .sheet(isPresented: $scanningGrant) {
            QRScannerView { code in
                scanningGrant = false
                model.acceptEmergencyGrant(qrText: code)
            }
            .ignoresSafeArea()
        }
    }

    private var header: some View {
        VStack(spacing: Theme.space4) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 52, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 112, height: 112)
                .glassCircle(tint: .white)
                .accessibilityHidden(true)
                .padding(.top, Theme.space6)
            Text(Self.title(for: trigger))
                .font(Theme.display).foregroundStyle(.white)
                .multilineTextAlignment(.center)
            if let trigger {
                Text("Cause : \(trigger.label)")
                    .font(Theme.bodyLarge).foregroundStyle(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
            }
            Text("Le coffre est fermé. La centrale a été prévenue.")
                .font(Theme.bodyLarge).foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
            Label("Verrouillage RobAir actif", systemImage: "lock.fill")
                .font(Theme.labelLarge).foregroundStyle(.white)
                .padding(.horizontal, Theme.space4).padding(.vertical, Theme.space2)
                .background(.white.opacity(0.18), in: Capsule())
        }
    }

    private var actions: some View {
        VStack(spacing: Theme.space3) {
            BigButton("Lever l'alerte avec Face ID", systemImage: "faceid", kind: .onDanger) {
                Task { await model.liftAlertWithFaceID() }
            }
            if model.faceIDFailures > 0 {
                Text(model.faceIDFailures == 1 ? "Face ID a échoué 1 fois." : "Face ID a échoué \(model.faceIDFailures) fois.")
                    .font(Theme.bodyMedium).foregroundStyle(.white.opacity(0.9))
            }
        }
        .padding(.top, Theme.space4)
    }

    @ViewBuilder
    private var emergencySection: some View {
        if let session = model.emergency {
            // Maquette 09 : code à comparer + QR de secours.
            VStack(spacing: Theme.space4) {
                Label("Déverrouillage de secours", systemImage: "lock.open")
                    .font(Theme.headlineMedium).foregroundStyle(Theme.onSurface)
                Text("Le même code doit s'afficher sur le Mac.")
                    .font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                    .multilineTextAlignment(.center)
                CodeDigits(code: session.request.shortCode, size: 34)
                    .minimumScaleFactor(0.6)
                if let qr = try? QRPayload.encode(session.request, prefix: QRPayload.emergencyRequestPrefix) {
                    QRCodeImage(text: qr)
                        .frame(width: 220, height: 220)
                        .padding(Theme.space3)
                        .background(.white, in: RoundedRectangle(cornerRadius: Theme.radiusField, style: .continuous))
                }
                if let message = model.emergencyMessage {
                    Text(message).font(Theme.bodySmall).foregroundStyle(Theme.onSurfaceVariant)
                        .multilineTextAlignment(.center)
                }
                Text("Cela lève le verrouillage de RobAir, pas celui de l'iPhone. Le coffre demandera toujours Face ID.")
                    .font(Theme.bodySmall).foregroundStyle(Theme.outline)
                    .multilineTextAlignment(.center)
                BigButton("Scanner la réponse du Mac", systemImage: "qrcode.viewfinder") { scanningGrant = true }
            }
            .padding(Theme.space6)
            .frame(maxWidth: .infinity)
            .background(Theme.surfaceContainerLowest.opacity(0.94),
                        in: RoundedRectangle(cornerRadius: Theme.radiusHero, style: .continuous))
        } else {
            VStack(spacing: Theme.space2) {
                Button {
                    model.startEmergencyUnlock()
                } label: {
                    HStack(spacing: Theme.space2) {
                        Text("Déverrouillage de secours par le Mac").font(Theme.headlineSmall)
                        Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.vertical, Theme.space3)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Text("Cela lève le verrouillage de RobAir, pas celui de l'iPhone. Le coffre demandera toujours Face ID.")
                    .font(Theme.bodySmall).foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
            }
        }
    }

    static func title(for trigger: TelemetryTrigger?) -> String {
        switch trigger {
        case .bleDisconnected?, .signalLow?: return "Balise hors de portée"
        case .beaconProofFailed?: return "Balise non reconnue"
        case .failSafe?: return "Verrouillage de sécurité"
        default: return "Alerte RobAir"
        }
    }
}
