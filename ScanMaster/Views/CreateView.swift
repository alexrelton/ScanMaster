import SwiftUI
import CoreImage.CIFilterBuiltins
import SwiftData

struct CreateView: View {
    @State private var selectedType: QRContentType = .url
    @State private var inputText = ""
    @State private var wifiSSID = ""
    @State private var wifiPassword = ""
    @State private var wifiSecurity = "WPA"
    @State private var contactName = ""
    @State private var contactPhone = ""
    @State private var contactEmail = ""
    @State private var contactOrg = ""

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Template grid
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                            ForEach(QRContentType.allCases, id: \.self) { type in
                                templateCard(type)
                            }
                        }
                        .padding(.horizontal, 20)

                        // Input form
                        VStack(alignment: .leading, spacing: 8) {
                            inputForm
                        }
                        .padding(.horizontal, 20)

                        // QR Preview
                        if !qrString.isEmpty {
                            qrPreview
                        }

                        // Actions
                        if !qrString.isEmpty {
                            HStack(spacing: 12) {
                                Button {
                                    saveGenerated()
                                } label: {
                                    Label("Сохранить", systemImage: "square.and.arrow.down")
                                        .font(.system(size: 16, weight: .semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 16)
                                        .background(Color.accentPurple)
                                        .foregroundColor(.white)
                                        .cornerRadius(16)
                                }

                                Button {
                                    shareQR()
                                } label: {
                                    Label("Share", systemImage: "square.and.arrow.up")
                                        .font(.system(size: 16, weight: .semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 16)
                                        .background(Color.white.opacity(0.08))
                                        .foregroundColor(.primary)
                                        .cornerRadius(16)
                                }
                            }
                            .padding(.horizontal, 20)
                        }

                        Spacer(minLength: 100)
                    }
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Создать")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: - Template Card

    private func templateCard(_ type: QRContentType) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedType = type
                clearInputs()
            }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: type.icon)
                    .font(.system(size: 26))
                Text(type.label)
                    .font(.system(size: 12, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(selectedType == type ? Color.accentPurple.opacity(0.1) : Color.cardBg)
            .foregroundColor(selectedType == type ? .accentPurpleLight : .secondary)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(selectedType == type ? Color.accentPurple : .clear, lineWidth: 2)
            )
        }
    }

    // MARK: - Input Form

    @ViewBuilder
    private var inputForm: some View {
        switch selectedType {
        case .url:
            formField("Адрес сайта", placeholder: "https://example.com", text: $inputText)
        case .wifi:
            formField("Имя сети (SSID)", placeholder: "MyNetwork", text: $wifiSSID)
            formField("Пароль", placeholder: "••••••••", text: $wifiPassword)
            Picker("Шифрование", selection: $wifiSecurity) {
                Text("WPA/WPA2").tag("WPA")
                Text("WEP").tag("WEP")
                Text("Без пароля").tag("nopass")
            }
            .pickerStyle(.segmented)
        case .contact:
            formField("Имя Фамилия", placeholder: "Иван Иванов", text: $contactName)
            formField("Телефон", placeholder: "+7 999 123-45-67", text: $contactPhone)
            formField("Email", placeholder: "user@mail.ru", text: $contactEmail)
            formField("Организация", placeholder: "Компания", text: $contactOrg)
        case .phone:
            formField("Номер телефона", placeholder: "+7 999 123-45-67", text: $inputText)
        case .email:
            formField("Адрес почты", placeholder: "user@example.com", text: $inputText)
        case .sms:
            formField("Номер телефона", placeholder: "+7 999 123-45-67", text: $inputText)
        case .geo:
            formField("Координаты", placeholder: "55.7558, 37.6173", text: $inputText)
        case .calendar:
            formField("Название события", placeholder: "Встреча", text: $inputText)
        case .crypto:
            formField("Адрес кошелька", placeholder: "bc1q...", text: $inputText)
        case .text:
            formField("Текст", placeholder: "Любой текст...", text: $inputText)
        }
    }

    private func formField(_ label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .tracking(1)

            TextField(placeholder, text: text)
                .padding(14)
                .background(Color.bgTertiary)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                )
        }
    }

    // MARK: - QR Preview

    private var qrPreview: some View {
        VStack {
            if let image = generateQR(qrString) {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .aspectRatio(1, contentMode: .fit)
                    .frame(width: 200, height: 200)
                    .background(Color.white)
                    .cornerRadius(16)
            }
        }
    }

    // MARK: - QR String Builder

    private var qrString: String {
        switch selectedType {
        case .url:
            return inputText
        case .wifi:
            guard !wifiSSID.isEmpty else { return "" }
            return "WIFI:S:\(wifiSSID);T:\(wifiSecurity);P:\(wifiPassword);;"
        case .contact:
            guard !contactName.isEmpty else { return "" }
            let parts = contactName.components(separatedBy: " ")
            let first = parts.first ?? ""
            let last = parts.dropFirst().joined(separator: " ")
            var vcard = "BEGIN:VCARD\nVERSION:3.0\nN:\(last);\(first)\nFN:\(contactName)\n"
            if !contactPhone.isEmpty { vcard += "TEL:\(contactPhone)\n" }
            if !contactEmail.isEmpty { vcard += "EMAIL:\(contactEmail)\n" }
            if !contactOrg.isEmpty { vcard += "ORG:\(contactOrg)\n" }
            vcard += "END:VCARD"
            return vcard
        case .phone:
            return inputText.isEmpty ? "" : "tel:\(inputText)"
        case .email:
            return inputText.isEmpty ? "" : "mailto:\(inputText)"
        case .sms:
            return inputText.isEmpty ? "" : "sms:\(inputText)"
        case .geo:
            return inputText.isEmpty ? "" : "geo:\(inputText)"
        case .calendar:
            guard !inputText.isEmpty else { return "" }
            return "BEGIN:VEVENT\nSUMMARY:\(inputText)\nEND:VEVENT"
        case .crypto:
            return inputText.isEmpty ? "" : "bitcoin:\(inputText)"
        case .text:
            return inputText
        }
    }

    // MARK: - QR Generator

    private func generateQR(_ string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"

        guard let output = filter.outputImage else { return nil }
        let scale = 200.0 / output.extent.width
        let scaled = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    // MARK: - Actions

    private func saveGenerated() {
        guard !qrString.isEmpty else { return }
        let code = GeneratedCode(content: qrString, contentType: selectedType, label: inputText.isEmpty ? nil : inputText)
        modelContext.insert(code)

        let impact = UINotificationFeedbackGenerator()
        impact.notificationOccurred(.success)
    }

    private func shareQR() {
        guard let image = generateQR(qrString) else { return }
        let av = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let root = scene.windows.first?.rootViewController {
            root.present(av, animated: true)
        }
    }

    private func clearInputs() {
        inputText = ""
        wifiSSID = ""
        wifiPassword = ""
        contactName = ""
        contactPhone = ""
        contactEmail = ""
        contactOrg = ""
    }
}

#Preview {
    CreateView()
        .modelContainer(for: GeneratedCode.self)
}
