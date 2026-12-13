// MainView.swift (iPhone, Capteur) : état, armement, balise, centrale, coffre.
// Habillage : maquettes Stitch 06 (désarmé), 07 (armé), 10 (coffre ouvert).

import os
import SwiftUI
import RobAirKit

struct MainView: View {
    @EnvironmentObject private var model: AppModel
    @AppStorage("robair.mode") private var modeRaw = ""
    @State private var scanningBeacon = false
    @State private var confirmForgetCentrale = false
    @State private var showMore = false

    private var isArmed: Bool { model.protection == .armed }

    var body: some View {
        ZStack {
            AmbientBackground(mood: isArmed ? .protected : .calm)
            ScrollView {
                VStack(spacing: Theme.space6) {
                    hero
                    statusCard
                    mainAction
                    vaultCard
                    beaconCard
                    moreCard
                }
                .padding(.horizontal, Theme.space4)
                .padding(.bottom, Theme.space6)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
        }
        .sheet(isPresented: $scanningBeacon) {
            QRScannerView { code in
                scanningBeacon = false
                Task { await model.pairBeacon(qrText: code) }
            }
            .ignoresSafeArea()
        }
        .confirmationDialog("Oublier la centrale ? Les clés, le coffre et la file de télémétrie seront effacés.",
                            isPresented: $confirmForgetCentrale, titleVisibility: .visible) {
            Button("Oublier et effacer", role: .destructive) { Task { await model.forgetCentrale() } }
        }
    }

    // MARK: Maquettes 06 / 07 : état de la protection

    private var hero: some View {
        VStack(spacing: Theme.space3) {
            HeroIcon(systemImage: isArmed ? "checkmark.shield.fill" : "shield",
                     tint: isArmed ? Theme.success : Theme.neutral, size: 120)
            Text(isArmed ? "Protégé" : "Non protégé")
                .font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
            Text(isArmed ? "La surveillance est active." : "La surveillance est en pause.")
                .font(Theme.bodyLarge).foregroundStyle(Theme.onSurfaceVariant)
        }
        .padding(.top, Theme.space4)
        .accessibilityElement(children: .combine)
    }

    private var statusCard: some View {
        VStack(spacing: Theme.space4) {
            StateRow(systemImage: "dot.radiowaves.left.and.right", title: "Balise",
                     value: Self.beaconWord(model.beacon), color: Self.beaconColor(model.beacon))
            Divider().overlay(Theme.outlineVariant.opacity(0.5))
            StateRow(systemImage: "laptopcomputer", title: "Centrale",
                     value: Self.channelWord(model.channel),
                     color: model.channel == .established ? Theme.success : Theme.warning)
            Divider().overlay(Theme.outlineVariant.opacity(0.5))
            StateRow(systemImage: model.vaultOpen ? "lock.open.fill" : "lock.fill", title: "Coffre",
                     value: model.vaultOpen ? "Ouvert" : "Fermé",
                     color: model.vaultOpen ? Theme.primary : Theme.onSurfaceVariant)
        }
        .padding(Theme.space4)
        .glassCard()
    }

    @ViewBuilder
    private var mainAction: some View {
        VStack(spacing: Theme.space3) {
            if isArmed {
                BigButton("Désarmer avec Face ID", systemImage: "faceid", kind: .secondary) {
                    Task { await model.disarm() }
                }
            } else {
                BigButton("Armer la surveillance", systemImage: "lock.shield.fill") { model.arm() }
                    .disabled(model.beacon != .present)
                if model.beacon != .present {
                    Text("Gardez la balise près de cet iPhone pour pouvoir armer.")
                        .font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                        .multilineTextAlignment(.center)
                }
            }
            if model.channel != .established {
                BigButton("Se connecter à la centrale", systemImage: "faceid", kind: .secondary) {
                    Task { await model.connectToCentrale() }
                }
            }
        }
        .glassGroup()
    }

    // MARK: Maquette 10 : coffre

    private var vaultCard: some View {
        VStack(alignment: .leading, spacing: Theme.space4) {
            cardHeader(model.vaultOpen ? "Coffre ouvert" : "Coffre",
                       systemImage: model.vaultOpen ? "lock.open.fill" : "lock.fill",
                       tint: model.vaultOpen ? Theme.success : Theme.primary)
            if model.vaultOpen {
                TextEditor(text: $model.vaultText)
                    .font(Theme.bodyLarge)
                    .scrollContentBackground(.hidden)
                    .padding(Theme.space2)
                    .frame(minHeight: 160)
                    .background(Theme.surfaceContainerLowest.opacity(0.75),
                                in: RoundedRectangle(cornerRadius: Theme.radiusField, style: .continuous))
                    .privacySensitive()
                Label("Le coffre se referme tout seul en cas d'alerte.", systemImage: "info.circle")
                    .font(Theme.bodySmall).foregroundStyle(Theme.onSurfaceVariant)
                BigButton("Enregistrer", systemImage: "square.and.arrow.down", kind: .secondary) { model.saveVault() }
                BigButton("Fermer le coffre", systemImage: "lock.fill") { model.closeVault(save: true) }
            } else {
                Text("Vos notes secrètes, protégées par Face ID.")
                    .font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                BigButton("Ouvrir avec Face ID", systemImage: "faceid", kind: .secondary) {
                    Task { await model.openVault() }
                }
            }
        }
        .padding(Theme.space4)
        .glassCard()
    }

    // MARK: Balise

    private var beaconCard: some View {
        VStack(alignment: .leading, spacing: Theme.space4) {
            cardHeader("Balise", systemImage: "dot.radiowaves.left.and.right", tint: Theme.primary)
            // RT-2 : modifier la balise exige d'être désarmé + Face ID (vérifié aussi dans AppModel).
            if model.beaconPaired {
                BigButton("Oublier la balise (Face ID)", systemImage: "trash", kind: .destructive) {
                    Task { await model.forgetBeacon() }
                }
                .disabled(model.protection != .disarmed)
            } else {
                Text("Sur l'autre iPhone, ouvrez RobAir en mode Balise et affichez son QR code.")
                    .font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                BigButton("Scanner le QR code de la balise", systemImage: "qrcode.viewfinder") { scanningBeacon = true }
                    .disabled(model.protection != .disarmed)
            }
        }
        .padding(Theme.space4)
        .glassCard()
    }

    // MARK: Réglages (repliés : rarement utiles)

    private var moreCard: some View {
        VStack(alignment: .leading, spacing: Theme.space4) {
            Button {
                withAnimation(.snappy) { showMore.toggle() }
            } label: {
                HStack {
                    cardHeader("Réglages", systemImage: "gearshape", tint: Theme.onSurfaceVariant)
                    Spacer()
                    Image(systemName: showMore ? "chevron.up" : "chevron.down")
                        .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.outline)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showMore {
                if let last = model.lastDelivery {
                    Text(last).font(Theme.bodySmall).foregroundStyle(Theme.onSurfaceVariant)
                }
                if model.queuedTelemetry > 0 {
                    Text("Messages en attente d'envoi : \(model.queuedTelemetry)")
                        .font(Theme.bodySmall).foregroundStyle(Theme.onSurfaceVariant)
                }
                BigButton("Envoyer un essai à la centrale", systemImage: "paperplane", kind: .secondary) {
                    model.sendTestTelemetry()
                }
                BigButton("Changer le rôle de cet iPhone", systemImage: "arrow.left.arrow.right", kind: .secondary) {
                    modeRaw = ""
                }
                .disabled(model.protection != .disarmed)
                BigButton("Oublier cette centrale (Face ID)", systemImage: "trash", kind: .destructive) {
                    confirmForgetCentrale = true
                }
                .disabled(model.protection != .disarmed)
            }
        }
        .padding(Theme.space4)
        .glassCard()
    }

    private func cardHeader(_ title: String, systemImage: String, tint: Color) -> some View {
        Label {
            Text(title).font(Theme.headlineMedium).foregroundStyle(Theme.onSurface)
        } icon: {
            Image(systemName: systemImage).foregroundStyle(tint)
        }
    }

    // MARK: Mots de tous les jours (jamais de chiffre de signal)

    static func beaconWord(_ status: BeaconStatus) -> String {
        switch status {
        case .present: return "Proche"
        case .absent: return "Loin"
        case .unknown: return "Vérification…"
        case .unpaired: return "Pas encore liée"
        }
    }

    static func beaconColor(_ status: BeaconStatus) -> Color {
        switch status {
        case .present: return Theme.success
        case .absent: return Theme.danger
        case .unknown, .unpaired: return Theme.warning
        }
    }

    static func channelWord(_ state: ChannelClient.State) -> String {
        switch state {
        case .established: return "Connectée"
        case .connecting, .handshaking: return "Connexion…"
        case .idle: return "Pas connectée"
        case .failed: return "Injoignable"
        }
    }
}

/// Défi du Mac (§3.7) : l'utilisateur voit l'action demandée et confirme avec Face ID.
struct ChallengeView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack {
            AmbientBackground()
            VStack(spacing: Theme.space6) {
                Spacer(minLength: 0)
                HeroIcon(systemImage: "laptopcomputer", size: 104)
                VStack(spacing: Theme.space2) {
                    Text("La centrale demande").font(Theme.headlineLarge).foregroundStyle(Theme.onSurface)
                    Text(model.pendingChallenge?.action.label ?? "")
                        .font(Theme.headlineMedium).foregroundStyle(Theme.primary)
                        .multilineTextAlignment(.center)
                }
                WarningNote(text: "Confirmez seulement si c'est vous qui l'avez demandé sur le Mac.")
                Spacer(minLength: 0)
                VStack(spacing: Theme.space3) {
                    BigButton("Confirmer avec Face ID", systemImage: "faceid") {
                        Task { await model.respondToChallenge() }
                    }
                    BigButton("Refuser", systemImage: "xmark", kind: .secondary) { model.declineChallenge() }
                }
                .glassGroup()
            }
            .padding(Theme.space6)
        }
        .preferredColorScheme(.light)
    }
}
