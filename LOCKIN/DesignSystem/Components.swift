import SwiftUI

struct LockinCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let padding: CGFloat
    @ViewBuilder let content: () -> Content

    init(padding: CGFloat = 18, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .background(LockinTheme.surface(colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: LockinTheme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: LockinTheme.cornerRadius, style: .continuous)
                    .strokeBorder(LockinTheme.hairline(colorScheme), lineWidth: 0.75)
            )
    }
}

struct LockinSectionHeader: View {
    let title: String
    var trailingTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
            Spacer()
            if let trailingTitle, let action {
                Button(trailingTitle, action: action)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(LockinTheme.mindBlue)
            }
        }
        .padding(.horizontal, 4)
    }
}

struct LockinPrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var tint: Color = LockinTheme.mindBlue
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            LockinHaptics.medium()
            action()
        } label: {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.body.weight(.semibold))
                }
                Text(title)
                    .font(.body.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(isDisabled ? Color.gray.opacity(0.35) : tint)
            .foregroundStyle(tint == .white ? Color.black : Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .disabled(isDisabled)
        .buttonStyle(.plain)
    }
}

struct LockinEmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(LockinTheme.mindBlue)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }
}

struct DataProvenanceBadge: View {
    enum Kind: String {
        case measured = "Measured"
        case estimated = "Estimated"
        case aiInterpretation = "AI Insight"

        var color: Color {
            switch self {
            case .measured: return LockinTheme.bodyGreen
            case .estimated: return LockinTheme.disciplineAmber
            case .aiInterpretation: return LockinTheme.mindBlue
            }
        }
    }

    let kind: Kind

    var body: some View {
        Text(kind.rawValue)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(kind.color.opacity(0.16))
            .foregroundStyle(kind.color)
            .clipShape(Capsule())
    }
}
