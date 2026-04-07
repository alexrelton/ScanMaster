import SwiftUI

struct ResultSheet: View {
    let content: QRContent
    let onDismiss: () -> Void

    @State private var showCopied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Type chip
            HStack {
                Image(systemName: content.type.icon)
                Text(content.type.label)
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(chipColor)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(chipColor.opacity(0.15))
            .cornerRadius(20)
            .padding(.bottom, 16)

            // Content-specific view
            Group {
                switch content.type {
                case .url:
                    urlResult
                case .wifi:
                    wifiResult
                case .contact:
                    contactResult
                case .crypto:
                    cryptoResult
                case .phone, .sms:
                    phoneResult
                case .email:
                    emailResult
                case .geo:
                    geoResult
                case .calendar:
                    calendarResult
                case .text:
                    textResult
                }
            }

            Spacer(minLength: 20)

            // Primary action
            Button {
                ActionRouter.executePrimary(content)
                onDismiss()
            } label: {
                Text(ActionRouter.primaryAction(for: content))
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(primaryButtonColor)
                    .foregroundColor(.white)
                    .cornerRadius(16)
            }
            .padding(.bottom, 12)

            // Secondary actions
            HStack(spacing: 0) {
                secondaryButton(icon: "doc.on.doc", label: "Копировать") {
                    ActionRouter.copyToClipboard(content.rawValue)
                    withAnimation { showCopied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        withAnimation { showCopied = false }
                    }
                }
                secondaryButton(icon: "square.and.arrow.up", label: "Поделиться") {
                    ActionRouter.share(content)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.white.opacity(0.06))
            .cornerRadius(16)
        }
        .padding(24)
        .overlay {
            if showCopied {
                VStack {
                    Text("Скопировано")
                        .font(.system(size: 14, weight: .medium))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial)
                        .cornerRadius(10)
                    Spacer()
                }
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    // MARK: - Result Views

    private var urlResult: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(content.displayTitle)
                .font(.system(size: 22, weight: .bold))
            if let sub = content.displaySubtitle {
                Text(sub)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            safetyBadge
        }
    }

    private var wifiResult: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(content.displayTitle)
                    .font(.system(size: 22, weight: .bold))
                Text(content.displaySubtitle ?? "")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.bgTertiary)
            .cornerRadius(16)

            if let pass = content.details["password"], !pass.isEmpty {
                Button {
                    ActionRouter.copyToClipboard(pass)
                    withAnimation { showCopied = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        withAnimation { showCopied = false }
                    }
                } label: {
                    HStack {
                        Image(systemName: "key.fill")
                        Text("Копировать пароль")
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.accentPurpleLight)
                }
            }
        }
    }

    private var contactResult: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                // Avatar
                Text(initials(content.displayTitle))
                    .font(.system(size: 22, weight: .bold))
                    .frame(width: 60, height: 60)
                    .background(
                        LinearGradient(colors: [.accentPurple, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(content.displayTitle)
                        .font(.system(size: 20, weight: .bold))
                    if let sub = content.displaySubtitle, !sub.isEmpty {
                        Text(sub)
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                }
            }

            VStack(spacing: 0) {
                if let phone = content.details["phone"] {
                    detailRow(icon: "phone.fill", text: phone)
                }
                if let email = content.details["email"] {
                    detailRow(icon: "envelope.fill", text: email)
                }
                if let address = content.details["address"] {
                    detailRow(icon: "location.fill", text: address)
                }
            }
        }
    }

    private var cryptoResult: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(content.details["address"] ?? "")
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.secondary)
            if let amount = content.details["amount"], !amount.isEmpty {
                Text("\(amount) \(content.details["currency"] ?? "")")
                    .font(.system(size: 20, weight: .bold))
            }
            safetyBadge
        }
    }

    private var phoneResult: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(content.displayTitle)
                .font(.system(size: 28, weight: .bold))
            Text(content.type == .sms ? "SMS" : "Телефон")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
    }

    private var emailResult: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(content.displayTitle)
                .font(.system(size: 22, weight: .bold))
            Text("Email")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
    }

    private var geoResult: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(content.displayTitle)
                .font(.system(size: 20, weight: .bold, design: .monospaced))
            Text("Геолокация")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
    }

    private var calendarResult: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(content.displayTitle)
                .font(.system(size: 22, weight: .bold))
            if let sub = content.displaySubtitle {
                HStack {
                    Image(systemName: "mappin")
                    Text(sub)
                }
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            }
        }
    }

    private var textResult: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(content.rawValue)
                .font(.system(size: 16))
                .foregroundColor(.primary)
        }
    }

    // MARK: - Components

    private var safetyBadge: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.shield.fill")
            Text("Безопасная ссылка")
        }
        .font(.system(size: 14, weight: .medium))
        .foregroundColor(.scanGreen)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.scanGreen.opacity(0.1))
        .cornerRadius(10)
        .padding(.top, 12)
    }

    private func detailRow(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 20)
            Text(text)
                .font(.system(size: 15))
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) {
            Divider().opacity(0.2)
        }
    }

    private func secondaryButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(label)
            }
            .font(.system(size: 14))
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Helpers

    private var chipColor: Color {
        switch content.type {
        case .url: .scanBlue
        case .wifi: .scanGreen
        case .contact: .accentPurple
        case .crypto: .scanOrange
        case .phone, .sms: .scanCyan
        case .email: .scanRed
        case .geo: .scanRed
        case .calendar: .scanOrange
        case .text: .gray
        }
    }

    private var primaryButtonColor: Color {
        switch content.type {
        case .url: .accentPurple
        case .wifi: .scanGreen
        case .contact: .accentPurple
        case .crypto: .scanOrange
        case .phone: .scanGreen
        case .sms: .scanGreen
        case .email: .scanBlue
        case .geo: .scanRed
        case .calendar: .scanOrange
        case .text: .accentPurple
        }
    }

    private func initials(_ name: String) -> String {
        let parts = name.components(separatedBy: " ")
        let first = parts.first?.prefix(1) ?? ""
        let last = parts.count > 1 ? parts[1].prefix(1) : ""
        return "\(first)\(last)".uppercased()
    }
}
