import SwiftUI

// MARK: - Card bianca standard
struct UCPCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(UCPColor.card)
            .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.cardRadius, style: .continuous))
            .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
    }
}

// MARK: - Pulsante primario grande
struct UCPPrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var color: Color = UCPColor.red
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.title3.weight(.bold))
                }
                Text(title)
                    .font(.title3.weight(.bold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 56)
        }
        .background(color)
        .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.buttonRadius, style: .continuous))
        .shadow(color: color.opacity(0.35), radius: 6, y: 3)
        .accessibilityLabel(title)
    }
}

// MARK: - Pulsante secondario su sfondo scuro
struct UCPSecondaryButton: View {
    let title: String
    var systemImage: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.headline)
                }
                Text(title)
                    .font(.headline)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 52)
        }
        .background(UCPColor.navyLight)
        .clipShape(RoundedRectangle(cornerRadius: UCPMetrics.buttonRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: UCPMetrics.buttonRadius, style: .continuous)
                .strokeBorder(.white.opacity(0.15), lineWidth: 1)
        )
        .accessibilityLabel(title)
    }
}

// MARK: - Badge di stato (pillola)
struct UCPStatusBadge: View {
    let text: String
    var color: Color = UCPColor.green

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(color.opacity(0.15))
        .clipShape(Capsule())
        .accessibilityLabel(text)
    }
}

// MARK: - Chip icona circolare
struct UCPIconChip: View {
    let systemImage: String
    var tint: Color = UCPColor.navy
    var background: Color = UCPColor.cardIcon
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(background)
            .clipShape(Circle())
    }
}

// MARK: - Riga informativa (icona + titolo + valore)
struct UCPInfoRow: View {
    let systemImage: String
    let title: String
    let value: String
    var tint: Color = UCPColor.navy

    var body: some View {
        HStack(spacing: 12) {
            UCPIconChip(systemImage: systemImage, tint: tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(UCPColor.textMuted)
                Text(value)
                    .font(.headline)
                    .foregroundStyle(UCPColor.textDark)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Statistica per la barra di tracciamento
struct UCPStatTile: View {
    let systemImage: String
    let title: String
    let value: String
    var valueColor: Color = .white

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(.white)
            Text(title)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(value)
                .font(.headline.weight(.bold))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Campo modulo su card
struct UCPFormField: View {
    let systemImage: String
    let title: String
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            UCPIconChip(systemImage: systemImage)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(UCPColor.textDark)
                TextField(placeholder, text: $text)
                    .keyboardType(keyboard)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
    }
}

// MARK: - Intestazione con logo
struct UCPHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(.white)
                if let subtitle {
                    Text(subtitle)
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            Spacer()
            UCPLogo(height: 64)
        }
    }
}

// MARK: - Logo ufficiale (proporzioni originali)
struct UCPLogo: View {
    var height: CGFloat = 60

    var body: some View {
        Image(UCPBrand.logoAsset)
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .accessibilityLabel(UCPBrand.shortName)
    }
}

// MARK: - Sfondo standard
struct UCPBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(UCPColor.navy.ignoresSafeArea())
    }
}

extension View {
    func ucpBackground() -> some View { modifier(UCPBackground()) }
}
