// DashboardView.swift (Mac) : tableau de bord de la centrale (J1 §2.2).
// Habillage : maquette Stitch mac-2 (alerte) ; mêmes cartes de verre pour les autres états.
// État du capteur, carte des positions reçues, actions (défis Face ID, secours), journal d'audit.

import os
import SwiftUI
import MapKit
import RobAirKit

struct DashboardView: View {
    @EnvironmentObject private var model: CentraleModel
    @State private var confirmReset = false
    @State private var showRelay = false
    @State private var scanningEmergency = false

    var body: some View {
        ZStack {
            AmbientBackground(mood: model.display == .armed ? .protected : .calm)
            VStack(spacing: Theme.space4) {
                StatusBanner(display: model.display, trigger: model.lastTrigger)
                HStack(alignment: .top, spacing: Theme.space4) {
                    ScrollView {
                        SidePanel(confirmReset: $confirmReset, showRelay: $showRelay, scanningEmergency: $scanningEmergency)
                            .padding(2)
                    }
                    .frame(width: 340)
                    VStack(spacing: Theme.space4) {
                        PositionsMap(points: model.points)
                        JournalView()
                    }
                }
            }
            .padding(Theme.space6)
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: Binding(get: { model.invitation != nil }, set: { if !$0 { model.cancelPairing() } })) {
            PairingSheet().environmentObject(model)
        }
        .sheet(isPresented: Binding(get: { model.pendingEmergency != nil }, set: { if !$0 { model.dismissEmergency() } })) {
            EmergencySheet().environmentObject(model)
        }
        .sheet(isPresented: $showRelay) { RelaySettingsSheet().environmentObject(model) }
        .sheet(isPresented: $scanningEmergency) {
            QRWebcamScanner { text in
                scanningEmergency = false
                model.receiveEmergency(qrText: text)
            }
            .frame(width: 520, height: 420)
        }
        .confirmationDialog("Réinitialiser la centrale ?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Effacer clés, appairage, relais et journal", role: .destructive) { model.resetCentrale() }
        } message: {
            Text("À faire en fin de séance sur un Mac prêté. L'iPhone devra être réappairé.")
        }
        .alert("Erreur", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

private struct StatusBanner: View {
    let display: CentraleDisplay
    let trigger: TelemetryTrigger?

    var body: some View {
        HStack(spacing: Theme.space4) {
            Image(systemName: display.symbol)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(tint, in: Circle())
                .shadow(color: tint.opacity(0.35), radius: 14, y: 6)
            VStack(alignment: .leading, spacing: Theme.space1) {
                Text(Self.title(display)).font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
                if display == .alert, let trigger {
                    Text("Cause : \(trigger.label)").font(Theme.bodyLarge).foregroundStyle(Theme.danger)
                } else {
                    Text(Self.subtitle(display)).font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
                }
            }
            Spacer()
        }
        .padding(Theme.space6)
        .glassCard(tint: display == .alert ? Theme.danger : nil)
    }

    private var tint: Color {
        switch display {
        case .notPaired, .disarmed: return Theme.neutral
        case .unverified: return Theme.warning
        case .armed: return Theme.success
        case .alert: return Theme.danger
        }
    }

    // Mots simples (le modèle garde ses libellés courts en majuscules).
    static func title(_ display: CentraleDisplay) -> String {
        switch display {
        case .notPaired: return "Aucun iPhone appairé"
        case .unverified: return "iPhone non vérifié"
        case .disarmed: return "Surveillance en pause"
        case .armed: return "Protégé"
        case .alert: return "Alerte : vol probable"
        }
    }

    static func subtitle(_ display: CentraleDisplay) -> String {
        switch display {
        case .notPaired: return "Cliquez sur « Appairer un iPhone » pour commencer."
        case .unverified: return "Les nouvelles de l'iPhone n'ont pas pu être vérifiées."
        case .disarmed: return "L'iPhone n'est pas surveillé."
        case .armed: return "L'iPhone est surveillé, la balise est proche."
        case .alert: return ""
        }
    }
}

private struct SidePanel: View {
    @EnvironmentObject private var model: CentraleModel
    @Binding var confirmReset: Bool
    @Binding var showRelay: Bool
    @Binding var scanningEmergency: Bool

    @State private var showDetails = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space4) {
            card("iPhone appairé", systemImage: "iphone") {
                if model.paired != nil {
                    StateRow(systemImage: "shield", title: "Surveillance",
                             value: model.lastStatus?.protectionState.label ?? "—")
                    StateRow(systemImage: "dot.radiowaves.left.and.right", title: "Balise",
                             value: Self.beaconWord(model.lastStatus?.beacon),
                             color: model.lastStatus?.beacon == .present ? Theme.success : Theme.onSurfaceVariant)
                    StateRow(systemImage: "link", title: "Liaison",
                             value: model.sessionActive ? "Connectée" : "Pas connectée",
                             color: model.sessionActive ? Theme.success : Theme.warning)
                    StateRow(systemImage: "clock", title: "Dernières nouvelles",
                             value: model.lastSeen.map { $0.formatted(date: .omitted, time: .shortened) } ?? "—")
                } else {
                    Text("Aucun iPhone appairé.").font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
                }
            }

            BigButton(model.paired == nil ? "Appairer un iPhone" : "Réappairer un iPhone", systemImage: "qrcode") {
                model.beginPairing()
            }

            if model.paired != nil {
                card("Actions", systemImage: "hand.tap") {
                    Text("L'iPhone demandera Face ID.").font(Theme.bodySmall).foregroundStyle(Theme.onSurfaceVariant)
                    if let pending = model.pendingChallenge {
                        ProgressView("En attente de Face ID : \(pending.label)").font(Theme.bodyMedium)
                    }
                    BigButton("Fin d'alerte (téléphone retrouvé)", systemImage: "checkmark.circle", kind: .secondary) {
                        model.request(.endAlert)
                    }
                    .disabled(!model.sessionActive)
                    BigButton("Désarmer la surveillance", systemImage: "shield.slash", kind: .secondary) {
                        model.request(.disarm)
                    }
                    .disabled(!model.sessionActive)
                    BigButton("Lire une demande de secours", systemImage: "camera.viewfinder", kind: .secondary) {
                        scanningEmergency = true
                    }
                    if model.display == .alert {
                        BigButton("Acquitter l'alerte sans preuve…", systemImage: "exclamationmark.triangle", kind: .destructive) {
                            model.acknowledgeAlertLocally()
                        }
                    }
                }
            }

            card("Centrale", systemImage: "desktopcomputer") {
                if model.isOperatorUnlocked {
                    StateRow(systemImage: "lock.open.fill", title: "Ouverte", value: "Accepte l'iPhone", color: Theme.success)
                    BigButton("Verrouiller", systemImage: "lock.fill", kind: .secondary) { model.lockCentrale() }
                } else {
                    StateRow(systemImage: "lock.fill", title: "Verrouillée", value: "Refuse l'iPhone", color: Theme.warning)
                    BigButton("Déverrouiller (Touch ID)", systemImage: "touchid") { model.unlockCentrale() }
                }

                DisclosureGroup(isExpanded: $showDetails) {
                    VStack(alignment: .leading, spacing: Theme.space2) {
                        row("Nom Bonjour", model.serviceName)
                        row("Clé maîtresse", model.keyStorage)
                        row("Clé HPKE", model.encryptionEpoch.map { "époque \($0)" } ?? "à créer (Touch ID)")
                        row("Relais", model.relayStatus)
                        if let paired = model.paired {
                            row("Pseudonyme", paired.shortName)
                            row("Positions reçues", "\(model.points.count)")
                        }
                        Button("Réglages du relais…") { showRelay = true }
                        if model.paired != nil {
                            Button("Interroger le relais maintenant") { model.pollRelay() }
                                .disabled(model.paired?.mailbox == nil)
                        }
                    }
                    .font(Theme.bodySmall)
                    .padding(.top, Theme.space2)
                } label: {
                    Text("Détails techniques").font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                }
            }

            VStack(spacing: Theme.space3) {
                if model.paired != nil {
                    BigButton("Oublier cet iPhone", systemImage: "iphone.slash", kind: .destructive) { model.forgetIPhone() }
                }
                BigButton("Réinitialiser la centrale", systemImage: "trash", kind: .destructive) { confirmReset = true }
            }
            .glassGroup()
        }
    }

    private func card<Content: View>(_ title: String, systemImage: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
            Label {
                Text(title).font(Theme.headlineSmall).foregroundStyle(Theme.onSurface)
            } icon: {
                Image(systemName: systemImage).foregroundStyle(Theme.primary)
            }
            content()
        }
        .padding(Theme.space4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: Theme.radiusCard)
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(title).foregroundStyle(Theme.onSurfaceVariant)
            Spacer()
            Text(value).foregroundStyle(Theme.onSurface).multilineTextAlignment(.trailing).textSelection(.enabled)
        }
    }

    static func beaconWord(_ status: BeaconStatus?) -> String {
        switch status {
        case .present?: return "Proche"
        case .absent?: return "Loin"
        case .unknown?: return "Vérification…"
        case .unpaired?: return "Pas encore liée"
        case nil: return "—"
        }
    }
}

private struct PositionsMap: View {
    let points: [TelemetryPoint]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
            Label {
                Text("Où est l'iPhone ?").font(Theme.headlineSmall).foregroundStyle(Theme.onSurface)
            } icon: {
                Image(systemName: "location.fill").foregroundStyle(Theme.primary)
            }
            if points.isEmpty {
                VStack(spacing: Theme.space2) {
                    Image(systemName: "map").font(.system(size: 34)).foregroundStyle(Theme.outline)
                    Text("Aucune position. Elles n'apparaissent qu'en cas d'alerte.")
                        .font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                }
                .frame(maxWidth: .infinity, minHeight: 200)
            } else {
                Map(initialPosition: .automatic) {
                    ForEach(points) { point in
                        Marker(point.date.formatted(date: .omitted, time: .shortened), coordinate: point.coordinate)
                            .tint(point.id == points.last?.id ? .red : .orange)
                    }
                    if points.count > 1 {
                        MapPolyline(coordinates: points.map(\.coordinate)).stroke(.red, lineWidth: 2)
                    }
                }
                .frame(minHeight: 240)
                .clipShape(RoundedRectangle(cornerRadius: Theme.radiusField, style: .continuous))
                .id(points.count)   // recadre la carte à chaque nouvelle position
            }
        }
        .padding(Theme.space4)
        .glassCard()
    }
}

private struct JournalView: View {
    @EnvironmentObject private var model: CentraleModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space3) {
                HStack {
                    Label {
                        Text("Événements récents").font(Theme.headlineSmall).foregroundStyle(Theme.onSurface)
                    } icon: {
                        Image(systemName: "list.bullet.rectangle").foregroundStyle(Theme.primary)
                    }
                    Spacer()
                    switch model.integrity {
                    case .intact?:
                        Label("Intact", systemImage: "checkmark.seal.fill").foregroundStyle(Theme.success)
                    case .broken(let index)?:
                        Label("Rupture à l'entrée \(index)", systemImage: "xmark.seal.fill").foregroundStyle(Theme.danger)
                    case .truncated(let count)?:
                        Label("Tronqué (\(count) entrées attendues)", systemImage: "xmark.seal.fill").foregroundStyle(Theme.danger)
                    case nil:
                        EmptyView()
                    }
                    Button("Vérifier le journal") { model.verifyJournal() }
                        .controlSize(.large)
                }
                List(model.entries) { entry in
                    HStack(alignment: .top) {
                        Text(entry.date.formatted(date: .abbreviated, time: .standard))
                            .font(Theme.bodySmall.monospacedDigit()).foregroundStyle(Theme.onSurfaceVariant)
                            .frame(width: 150, alignment: .leading)
                        Image(systemName: icon(for: entry.kind)).foregroundStyle(color(for: entry.kind))
                        VStack(alignment: .leading) {
                            Text(entry.detail)
                            if entry.evidence != nil {
                                Label("Preuve signée", systemImage: "checkmark.seal")
                                    .font(Theme.labelMedium).foregroundStyle(Theme.onSurfaceVariant)
                            }
                        }
                    }
                    .listRowBackground(Color.clear)
                }
                .scrollContentBackground(.hidden)
        }
        .padding(Theme.space4)
        .glassCard()
    }

    private func icon(for kind: JournalEntry.Kind) -> String {
        switch kind {
        case .paired: return "link"
        case .unpaired: return "link.badge.plus"
        case .sessionOpened: return "lock.shield"
        case .sessionClosed: return "bolt.horizontal.circle"
        case .status: return "dot.radiowaves.left.and.right"
        case .alert: return "exclamationmark.triangle.fill"
        case .telemetry: return "location.fill"
        case .challenge: return "faceid"
        case .emergencyUnlock: return "key.fill"
        case .keyRotation: return "arrow.triangle.2.circlepath"
        case .relay: return "server.rack"
        case .anomaly: return "xmark.octagon.fill"
        case .reset: return "arrow.counterclockwise"
        }
    }

    private func color(for kind: JournalEntry.Kind) -> Color {
        switch kind {
        case .alert, .anomaly: return .red
        case .telemetry, .emergencyUnlock: return .orange
        case .challenge: return .blue
        default: return .secondary
        }
    }
}
