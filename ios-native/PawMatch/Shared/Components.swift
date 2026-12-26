import SwiftUI
import UIKit

// MARK: - Buttons

struct PrimaryButtonStyle: ButtonStyle {
    enum Kind { case ink, honey, outline, ghost }
    var kind: Kind = .ink

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(kind == .ink ? Color.white : Theme.ink)
            .background(background)
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(kind == .outline ? Theme.line : .clear, lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 26))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }

    private var background: Color {
        switch kind { case .ink: return Theme.ink; case .honey: return Theme.honey; case .outline, .ghost: return .clear }
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static func pm(_ kind: PrimaryButtonStyle.Kind = .ink) -> PrimaryButtonStyle { PrimaryButtonStyle(kind: kind) }
}

/// A button that shows a spinner while busy.
struct BusyButton: View {
    let title: String
    var kind: PrimaryButtonStyle.Kind = .ink
    var busy = false
    var disabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            if busy { ProgressView().tint(kind == .ink ? .white : Theme.ink) } else { Text(title) }
        }
        .buttonStyle(.pm(kind))
        .disabled(busy || disabled)
        .opacity(disabled ? 0.4 : 1)
    }
}

// MARK: - Chips and pills

struct Chip: View {
    let title: String
    var on = false
    var action: (() -> Void)?

    var body: some View {
        let label = Text(title)
            .font(.system(size: 14, weight: .semibold))
            .padding(.horizontal, 14).padding(.vertical, 9)
            .foregroundStyle(on ? Color.white : Theme.ink)
            .background(on ? Theme.ink : Color.white)
            .overlay(Capsule().stroke(on ? Theme.ink : Theme.line, lineWidth: 1))
            .clipShape(Capsule())
        if let action { Button(action: action) { label }.buttonStyle(.plain) } else { label }
    }
}

struct Pill: View {
    let icon: String
    let text: String
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold))
            Text(text).font(.system(size: 13, weight: .semibold))
        }
        .padding(.horizontal, 12).padding(.vertical, 7)
        .foregroundStyle(Theme.ink)
        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
    }
}

/// Wraps children onto new lines (chips, tags).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > width, x > 0 { x = 0; y += rowH + spacing; rowH = 0 }
            x += s.width + spacing; rowH = max(rowH, s.height)
        }
        return CGSize(width: width, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += rowH + spacing; rowH = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing; rowH = max(rowH, s.height)
        }
    }
}

// MARK: - Photos

/// A photo from Cloudinary or a small built-in data image, or a soft placeholder.
struct PetPhoto: View {
    let url: String?
    var placeholder = "pawprint.fill"

    var body: some View {
        ZStack {
            Theme.honeySoft
            if let url, url.hasPrefix("data:"), let img = Self.dataImage(url) {
                Image(uiImage: img).resizable().scaledToFill()
            } else if let url, let u = URL(string: url) {
                AsyncImage(url: u) { phase in
                    switch phase {
                    case .success(let image): image.resizable().scaledToFill()
                    case .failure: Image(systemName: "photo").foregroundStyle(Theme.muted)
                    default: ProgressView()
                    }
                }
            } else {
                Image(systemName: placeholder).font(.system(size: 40)).foregroundStyle(Theme.ink.opacity(0.75))
            }
        }
        .clipped()
    }

    static func dataImage(_ s: String) -> UIImage? {
        guard let comma = s.firstIndex(of: ",") else { return nil }
        return Data(base64Encoded: String(s[s.index(after: comma)...])).flatMap(UIImage.init(data:))
    }
}

/// Round photo, or the first letter of the name.
struct InitialAvatar: View {
    let name: String
    var photo: String?
    var size: CGFloat = 48

    var body: some View {
        ZStack {
            Theme.honeySoft
            if photo != nil {
                PetPhoto(url: photo)
            } else {
                Text(String(name.first ?? "?").uppercased()).font(.system(size: size * 0.4, weight: .heavy)).foregroundStyle(Theme.ink)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

// MARK: - States

struct EmptyStateView: View {
    let icon: String
    let title: String
    var text: String?
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 36)).frame(width: 110, height: 110).background(Theme.honeySoft).clipShape(Circle())
            Text(title).font(.system(size: 20, weight: .heavy)).multilineTextAlignment(.center)
            if let text { Text(text).font(.system(size: 15)).foregroundStyle(Theme.muted).multilineTextAlignment(.center) }
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ErrorStateView: View {
    let message: String
    let retry: () -> Void
    var body: some View {
        VStack(spacing: 16) {
            EmptyStateView(icon: "wifi.exclamationmark", title: message)
            Button(t("Try again"), action: retry).buttonStyle(.pm()).padding(.horizontal, 40)
        }
    }
}

struct SectionTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.muted)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 18).padding(.bottom, 4)
    }
}

/// Text field with the app's look.
struct PMField: View {
    let placeholder: String
    @Binding var text: String
    var secure = false
    var keyboard: UIKeyboardType = .default

    var body: some View {
        Group {
            if secure { SecureField(placeholder, text: $text) } else { TextField(placeholder, text: $text).keyboardType(keyboard) }
        }
        .textInputAutocapitalization(keyboard == .emailAddress ? .never : .sentences)
        .autocorrectionDisabled(keyboard == .emailAddress)
        .padding(.horizontal, 14).frame(minHeight: 50)
        .background(Theme.soft).clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct FieldError: View {
    let text: String?
    var body: some View {
        if let text { Text(t(text)).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.no).frame(maxWidth: .infinity, alignment: .leading) }
    }
}
