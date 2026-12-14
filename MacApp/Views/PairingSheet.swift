// PairingSheet.swift (Mac) : QR code d'invitation, puis empreinte courte à comparer (J1 §3.2).
// EmergencySheet : demande de déverrouillage de secours à autoriser par Touch ID (J1 §3.8).
// RelaySettingsSheet : réglages du relais aveugle (extension P2).

import os
import SwiftUI
import AppKit
import CoreImage.CIFilterBuiltins
import RobAirKit

// Habillage : maquettes Stitch mac-1 (appairer) et mac-3 (secours).
struct PairingSheet: View {
    @EnvironmentObject private var model: CentraleModel

    var body: some View {
        VStack(spacing: Theme.space6) {
            if let pending = model.pendingPairing {
                HeroIcon(systemImage: "iphone", size: 72)
                VStack(spacing: Theme.space2) {
                    Text("Comparez les codes").font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
                    Text("L'iPhone doit afficher exactement le même code.")
                        .font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
                }
                CodeDigits(code: pending.fingerprint, size: 46)
                    .padding(Theme.space6)
                    .glassCard()
                WarningNote(text: "Code différent ? Quelqu'un s'interpose : refusez.")
                HStack(spacing: Theme.space3) {
                    BigButton("Refuser", systemImage: "xmark", kind: .destructive) { model.confirmPairing(false) }
                    BigButton("Identiques : confirmer (Touch ID)", systemImage: "touchid") { model.confirmPairing(true) }
                        .keyboardShortcut(.defaultAction)
                }
                .glassGroup()
            } else if let invitation = model.invitation {
                VStack(spacing: Theme.space2) {
                    Text("Appairer un iPhone").font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
                    Text("Ouvrez RobAir sur l'iPhone à protéger (mode Capteur) et scannez ce QR code.")
                        .font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
                        .multilineTextAlignment(.center)
                }
                if let text = try? invitation.encodedForQRCode() {
                    QRImage(text: text)
                        .frame(width: 280, height: 280)
                        .padding(Theme.space4)
                        .background(.white, in: RoundedRectangle(cornerRadius: Theme.radiusCard, style: .continuous))
                        .shadow(color: Theme.primary.opacity(0.12), radius: 18, y: 8)
                }
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let remaining = Int(Date(millisecondsSince1970: invitation.expiresAtMs).timeIntervalSince(context.date))
                    Label(remaining > 0 ? "Valable encore \(remaining) s · une seule fois" : "Ce QR code a expiré",
                          systemImage: "timer")
                        .font(Theme.bodyMedium)
                        .foregroundStyle(remaining > 0 ? Theme.onSurfaceVariant : Theme.danger)
                }
                BigButton("Annuler", kind: .secondary) { model.cancelPairing() }
                    .frame(maxWidth: 240)
            }
        }
        .padding(32)
        .frame(minWidth: 480)
        .background(AmbientBackground())
        .preferredColorScheme(.light)
    }
}

struct EmergencySheet: View {
    @EnvironmentObject private var model: CentraleModel

    var body: some View {
        VStack(spacing: Theme.space6) {
            HeroIcon(systemImage: "lock.open", tint: Theme.warning, size: 72)
            VStack(spacing: Theme.space2) {
                Text("Déverrouillage de secours").font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
                Text("L'iPhone demande un déverrouillage.")
                    .font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
            }
            if let pending = model.pendingEmergency {
                VStack(spacing: Theme.space3) {
                    Text("Vérifiez que l'iPhone affiche ce code :").font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                    CodeDigits(code: pending.request.shortCode, size: 44)
                }
                .padding(Theme.space6)
                .glassCard()
                WarningNote(text: "Une demande peut être fausse : n'autorisez que si vous voyez l'iPhone et le même code.")
            }
            if let grant = model.emergencyGrantQR {
                Text("Accordé. Si l'iPhone ne l'a pas reçu, faites-lui scanner ce QR code :")
                    .font(Theme.bodyMedium).foregroundStyle(Theme.onSurface)
                    .multilineTextAlignment(.center)
                QRImage(text: grant)
                    .frame(width: 240, height: 240)
                    .padding(Theme.space4)
                    .background(.white, in: RoundedRectangle(cornerRadius: Theme.radiusCard, style: .continuous))
                BigButton("Fermer", kind: .secondary) { model.dismissEmergency() }
                    .frame(maxWidth: 240)
            } else {
                HStack(spacing: Theme.space3) {
                    BigButton("Refuser", systemImage: "xmark", kind: .destructive) { model.dismissEmergency() }
                    BigButton("Autoriser (Touch ID)", systemImage: "touchid") { model.grantEmergency() }
                }
                .glassGroup()
            }
        }
        .padding(32)
        .frame(minWidth: 500)
        .background(AmbientBackground())
        .preferredColorScheme(.light)
    }
}

struct RelaySettingsSheet: View {
    @EnvironmentObject private var model: CentraleModel
    @Environment(\.dismiss) private var dismiss
    @State private var url = ""
    @State private var pin = ""
    @State private var enrollmentKey = ""

    var body: some View {
        Form {
            Section {
                TextField("URL (https://…)", text: $url)
                TextField("Pin TLS (sortie de relay/tools/pin.sh)", text: $pin)
                SecureField("Clé d'enrôlement (sortie de « robair_relay.py init »)", text: $enrollmentKey)
            } header: {
                Text("Relais aveugle (extension P2)")
            } footer: {
                Text("Le relais ne voit que des messages chiffrés pour ce Mac et signés par l'iPhone. Il ne peut ni les lire ni les falsifier.")
            }
            HStack {
                Button("Annuler") { dismiss() }
                Spacer()
                Button("Enregistrer") {
                    model.saveRelaySettings(url: url, pin: pin, enrollmentKey: enrollmentKey)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 520)
        .onAppear {
            url = model.relaySettings?.url ?? ""
            pin = model.relaySettings?.pin ?? ""
        }
    }
}

struct QRImage: View {
    let text: String

    var body: some View {
        if let image = render() {
            Image(nsImage: image).interpolation(.none).resizable()
        }
    }

    private func render() -> NSImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)) else { return nil }
        let rep = NSCIImageRep(ciImage: output)
        let image = NSImage(size: rep.size)
        image.addRepresentation(rep)
        return image
    }
}
