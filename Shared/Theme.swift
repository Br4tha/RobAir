// Theme.swift (iPhone + Centrale) : jetons visuels de la maquette « RobAir - parcours complet » (style Liquid Glass).
// Purement visuel : aucune logique. Liquid Glass sur iOS 26 / macOS 26, verre dépoli (.ultraThinMaterial) avant.

import SwiftUI

enum Theme {
    // MARK: Couleurs
    static let primary = Color(hex: 0x0A84FF)
    static let success = Color(hex: 0x34C759)
    static let danger = Color(hex: 0xFF3B30)
    static let warning = Color(hex: 0xFF9500)
    static let neutral = Color(hex: 0x8E8E93)
    static let background = Color(hex: 0xFAF9FE)
    static let onSurface = Color(hex: 0x1A1B1F)
    static let onSurfaceVariant = Color(hex: 0x414754)
    static let outline = Color(hex: 0x717786)
    static let outlineVariant = Color(hex: 0xC0C6D6)
    static let surfaceContainer = Color(hex: 0xEEEDF3)
    static let surfaceContainerLow = Color(hex: 0xF4F3F8)
    static let surfaceContainerLowest = Color.white
    static let error = Color(hex: 0xBA1A1A)

    // MARK: Typographie (SF Pro)
    static let display = Font.system(size: 34, weight: .bold)
    static let headlineLarge = Font.system(size: 28, weight: .bold)
    static let headlineMedium = Font.system(size: 20, weight: .semibold)
    static let headlineSmall = Font.system(size: 17, weight: .semibold)
    static let bodyLarge = Font.system(size: 17)
    static let bodyMedium = Font.system(size: 15)
    static let bodySmall = Font.system(size: 13)
    static let labelLarge = Font.system(size: 13, weight: .medium)
    static let labelMedium = Font.system(size: 12, weight: .medium)
    static let labelSmall = Font.system(size: 11, weight: .semibold)
    /// Codes à comparer (6 chiffres) : gros, chiffres à chasse fixe.
    static func code(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .rounded).monospacedDigit() }

    // MARK: Rayons et espacements
    static let radius: CGFloat = 8
    static let radiusField: CGFloat = 14
    static let radiusCard: CGFloat = 24
    static let radiusHero: CGFloat = 30
    static let space1: CGFloat = 4
    static let space2: CGFloat = 8
    static let space3: CGFloat = 12
    static let space4: CGFloat = 16
    static let space6: CGFloat = 24

    /// Hauteur des gros boutons (cible tactile généreuse).
    static let buttonHeight: CGFloat = 56
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

// MARK: - Fond d'ambiance (halos flous, comme la maquette)

struct AmbientBackground: View {
    enum Mood { case calm, protected, danger }
    var mood: Mood = .calm

    var body: some View {
        ZStack {
            base
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                ZStack {
                    orb(colors.0, size: w * 0.95).position(x: w * 0.5, y: h * 0.02)
                    orb(colors.1, size: w * 0.8).position(x: w * 0.05, y: h * 0.42)
                    orb(colors.2, size: w * 0.85).position(x: w * 1.0, y: h * 0.62)
                    orb(colors.0, size: w * 0.9).position(x: w * 0.35, y: h * 1.0)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var base: Color {
        switch mood {
        case .calm, .protected: return Theme.background
        case .danger: return Theme.danger
        }
    }

    private var colors: (Color, Color, Color) {
        switch mood {
        case .calm: return (Color(hex: 0xD8E9FF), Color(hex: 0xCBE3FF), Color(hex: 0xDBE8FF))
        case .protected: return (Color(hex: 0xD6F5DE), Color(hex: 0xCBE3FF), Color(hex: 0xDDF7E4))
        case .danger: return (Color(hex: 0xFF6A5C), Color(hex: 0xD70015), Color(hex: 0xFF9385))
        }
    }

    private func orb(_ color: Color, size: CGFloat) -> some View {
        Circle().fill(color).frame(width: size, height: size).blur(radius: size * 0.28).opacity(0.75)
    }
}

// MARK: - Verre (cartes, pastilles)

extension View {
    /// Carte en verre : Liquid Glass si disponible, sinon verre dépoli avec liseré clair.
    @ViewBuilder
    func glassCard(cornerRadius: CGFloat = Theme.radiusCard, tint: Color? = nil) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.glassEffect(tint.map { Glass.regular.tint($0.opacity(0.18)) } ?? .regular,
                             in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .background((tint ?? .clear).opacity(0.10), in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.white.opacity(0.7), lineWidth: 1))
                .shadow(color: Color(hex: 0x006EF0).opacity(0.08), radius: 16, y: 8)
        }
    }

    /// Pastille ronde en verre (icône de tête d'écran).
    @ViewBuilder
    func glassCircle(tint: Color? = nil) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            self.glassEffect(tint.map { Glass.regular.tint($0.opacity(0.22)) } ?? .regular, in: Circle())
        } else {
            self
                .background(.ultraThinMaterial, in: Circle())
                .background((tint ?? .clear).opacity(0.12), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1))
                .shadow(color: (tint ?? Theme.primary).opacity(0.15), radius: 18, y: 8)
        }
    }

    /// Regroupe les éléments de verre voisins (fusion Liquid Glass sur iOS/macOS 26).
    @ViewBuilder
    func glassGroup(spacing: CGFloat = Theme.space4) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { self }
        } else {
            self
        }
    }
}

// MARK: - Gros boutons

/// Gros bouton pleine largeur : une icône SF Symbol + des mots simples.
struct BigButton: View {
    enum Kind {
        case primary          // action principale (bleu plein)
        case secondary        // action secondaire (verre)
        case destructive      // effacer / oublier (texte rouge sur verre)
        case onDanger         // sur fond rouge : bouton blanc, texte sombre
    }

    let title: String
    var systemImage: String? = nil
    var kind: Kind = .primary
    let action: () -> Void

    init(_ title: String, systemImage: String? = nil, kind: Kind = .primary, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.kind = kind
        self.action = action
    }

    var body: some View {
        styled(Button(action: action) { label })
    }

    private var label: some View {
        HStack(spacing: Theme.space2) {
            if let systemImage { Image(systemName: systemImage).font(.system(size: 19, weight: .semibold)) }
            Text(title).font(Theme.headlineSmall).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Self.usesGlass ? 6 : 0)
        .frame(minHeight: Self.usesGlass ? 0 : Theme.buttonHeight)
        .contentShape(Rectangle())
    }

    /// Le style verre ajoute déjà sa marge interne : on n'en remet qu'un peu pour viser ~56 pt.
    private static var usesGlass: Bool {
        if #available(iOS 26.0, macOS 26.0, *) { return true }
        return false
    }

    @ViewBuilder
    private func styled(_ button: Button<some View>) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            switch kind {
            case .primary:
                button.buttonStyle(.glassProminent).tint(Theme.primary).controlSize(.large)
            case .secondary:
                button.buttonStyle(.glass).tint(Theme.primary).foregroundStyle(Theme.primary).controlSize(.large)
            case .destructive:
                button.buttonStyle(.glass).foregroundStyle(Theme.danger).controlSize(.large)
            case .onDanger:
                button.buttonStyle(.glassProminent).tint(.white).foregroundStyle(Theme.onSurface).controlSize(.large)
            }
        } else {
            button.buttonStyle(FallbackPillStyle(kind: kind))
        }
    }
}

/// Repli avant iOS/macOS 26 : capsule pleine ou dépolie.
private struct FallbackPillStyle: ButtonStyle {
    let kind: BigButton.Kind
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, Theme.space4)
            .foregroundStyle(foreground)
            .background(background, in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(kind == .primary ? 0 : 0.7), lineWidth: 1))
            .shadow(color: shadow, radius: 12, y: 6)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.45)
    }

    private var foreground: Color {
        switch kind {
        case .primary: return .white
        case .secondary: return Theme.primary
        case .destructive: return Theme.danger
        case .onDanger: return Theme.onSurface
        }
    }

    private var background: AnyShapeStyle {
        switch kind {
        case .primary: return AnyShapeStyle(Theme.primary)
        case .secondary, .destructive: return AnyShapeStyle(.ultraThinMaterial)
        case .onDanger: return AnyShapeStyle(Color.white.opacity(0.92))
        }
    }

    private var shadow: Color {
        kind == .primary ? Theme.primary.opacity(0.3) : .black.opacity(0.06)
    }
}

// MARK: - Éléments récurrents

/// Icône de tête d'écran : SF Symbol dans une pastille de verre.
struct HeroIcon: View {
    let systemImage: String
    var tint: Color = Theme.primary
    var size: CGFloat = 96

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .regular))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .glassCircle(tint: tint)
            .background(Circle().fill(tint.opacity(0.18)).blur(radius: 24).scaleEffect(1.25))
            .accessibilityHidden(true)
    }
}

/// Pastille d'état (point coloré + mot simple), ex. « Connectée ».
struct StatusPill: View {
    let text: String
    var color: Color = Theme.success
    var foreground: Color = Theme.onSurfaceVariant

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).font(Theme.labelLarge).foregroundStyle(foreground)
        }
        .padding(.horizontal, Theme.space3)
        .padding(.vertical, 6)
        .glassCard(cornerRadius: 999)
    }
}

/// Ligne d'état d'une carte : icône, titre, valeur colorée.
struct StateRow: View {
    let systemImage: String
    let title: String
    let value: String
    var color: Color = Theme.onSurfaceVariant

    var body: some View {
        HStack(spacing: Theme.space3) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(title).font(Theme.bodyLarge).foregroundStyle(Theme.onSurface)
            Spacer(minLength: Theme.space2)
            Text(value).font(Theme.headlineSmall).foregroundStyle(color).multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Avertissement court (triangle orange + phrase).
struct WarningNote: View {
    let text: String
    var color: Color = Theme.warning

    var body: some View {
        HStack(alignment: .top, spacing: Theme.space2) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(color)
            Text(text).font(Theme.bodyMedium).foregroundStyle(Theme.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.space3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.radiusField, style: .continuous))
    }
}

/// Code à 6 chiffres à comparer entre deux appareils (« 482 917 »), chaque chiffre dans sa case.
struct CodeDigits: View {
    let code: String
    var size: CGFloat = 40
    var foreground: Color = Theme.onSurface

    var body: some View {
        HStack(spacing: size * 0.18) {
            ForEach(Array(code.enumerated()), id: \.offset) { _, char in
                if char == " " {
                    Color.clear.frame(width: size * 0.25, height: 1)
                } else {
                    Text(String(char))
                        .font(Theme.code(size))
                        .foregroundStyle(foreground)
                        .frame(width: size * 0.95, height: size * 1.4)
                        .background(Theme.surfaceContainerLowest.opacity(0.7),
                                    in: RoundedRectangle(cornerRadius: Theme.radiusField, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: Theme.radiusField, style: .continuous)
                            .strokeBorder(Theme.outlineVariant.opacity(0.6), lineWidth: 1))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(code)
    }
}
