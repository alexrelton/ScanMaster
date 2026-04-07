import Foundation

struct QRParser {

    static func parse(_ raw: String) -> QRContent {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        if let wifi = parseWiFi(trimmed) {
            return QRContent(
                type: .wifi,
                rawValue: trimmed,
                displayTitle: wifi.ssid,
                displaySubtitle: "\(wifi.security) • Пароль скрыт",
                details: ["ssid": wifi.ssid, "password": wifi.password, "security": wifi.security]
            )
        }

        if trimmed.hasPrefix("BEGIN:VCARD") {
            let contact = parseVCard(trimmed)
            return QRContent(
                type: .contact,
                rawValue: trimmed,
                displayTitle: contact.fullName,
                displaySubtitle: [contact.title, contact.organization].compactMap { $0 }.joined(separator: ", "),
                details: [
                    "name": contact.fullName,
                    "phone": contact.phone ?? "",
                    "email": contact.email ?? "",
                    "org": contact.organization ?? "",
                    "title": contact.title ?? "",
                    "address": contact.address ?? "",
                    "url": contact.url ?? ""
                ].filter { !$0.value.isEmpty }
            )
        }

        if trimmed.hasPrefix("MECARD:") {
            let contact = parseMeCard(trimmed)
            return QRContent(
                type: .contact,
                rawValue: trimmed,
                displayTitle: contact.fullName,
                displaySubtitle: nil,
                details: [
                    "name": contact.fullName,
                    "phone": contact.phone ?? "",
                    "email": contact.email ?? ""
                ].filter { !$0.value.isEmpty }
            )
        }

        if trimmed.hasPrefix("tel:") || trimmed.hasPrefix("TEL:") {
            let number = String(trimmed.dropFirst(4))
            return QRContent(type: .phone, rawValue: trimmed, displayTitle: number, displaySubtitle: nil, details: ["phone": number])
        }

        if trimmed.hasPrefix("sms:") || trimmed.hasPrefix("SMSTO:") || trimmed.hasPrefix("SMS:") {
            let parts = trimmed.replacingOccurrences(of: "sms:", with: "").replacingOccurrences(of: "SMSTO:", with: "")
            let components = parts.components(separatedBy: ["?", ":"])
            let number = components.first ?? parts
            return QRContent(type: .sms, rawValue: trimmed, displayTitle: number, displaySubtitle: "SMS", details: ["phone": number])
        }

        if trimmed.hasPrefix("mailto:") || trimmed.hasPrefix("MATMSG:") {
            let email = trimmed.hasPrefix("mailto:")
                ? trimmed.replacingOccurrences(of: "mailto:", with: "").components(separatedBy: "?").first ?? trimmed
                : extractField(trimmed, key: "TO") ?? trimmed
            return QRContent(type: .email, rawValue: trimmed, displayTitle: email, displaySubtitle: "Email", details: ["email": email])
        }

        if trimmed.hasPrefix("geo:") {
            let coords = trimmed.replacingOccurrences(of: "geo:", with: "").components(separatedBy: "?").first ?? ""
            return QRContent(type: .geo, rawValue: trimmed, displayTitle: coords, displaySubtitle: "Геолокация", details: ["coords": coords])
        }

        if trimmed.hasPrefix("BEGIN:VEVENT") {
            let cal = parseCalendar(trimmed)
            return QRContent(
                type: .calendar,
                rawValue: trimmed,
                displayTitle: cal.summary,
                displaySubtitle: cal.location,
                details: ["summary": cal.summary, "location": cal.location ?? "", "start": cal.startDate ?? ""]
            )
        }

        if let crypto = parseCrypto(trimmed) {
            return QRContent(
                type: .crypto,
                rawValue: trimmed,
                displayTitle: "\(crypto.currency): \(shortenAddress(crypto.address))",
                displaySubtitle: crypto.amount.map { "\($0) \(crypto.currency)" },
                details: ["currency": crypto.currency, "address": crypto.address, "amount": crypto.amount ?? ""]
            )
        }

        if trimmed.hasPrefix("otpauth://") {
            return QRContent(type: .text, rawValue: trimmed, displayTitle: "OTP / 2FA", displaySubtitle: "Код аутентификации", details: [:])
        }

        if let url = URL(string: trimmed), (trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://")) {
            let host = url.host ?? trimmed
            return QRContent(type: .url, rawValue: trimmed, displayTitle: host, displaySubtitle: trimmed, details: ["url": trimmed])
        }

        return QRContent(type: .text, rawValue: trimmed, displayTitle: String(trimmed.prefix(80)), displaySubtitle: nil, details: ["text": trimmed])
    }

    // MARK: - WiFi

    private static func parseWiFi(_ raw: String) -> WiFiData? {
        guard raw.hasPrefix("WIFI:") else { return nil }
        let ssid = extractField(raw, key: "S") ?? ""
        let password = extractField(raw, key: "P") ?? ""
        let security = extractField(raw, key: "T") ?? "nopass"
        let hidden = extractField(raw, key: "H") == "true"
        return WiFiData(ssid: ssid, password: password, security: security, hidden: hidden)
    }

    // MARK: - vCard

    private static func parseVCard(_ raw: String) -> ContactData {
        let lines = raw.components(separatedBy: .newlines)
        var firstName = "", lastName = "", fullName = ""
        var org: String?, title: String?, phone: String?, email: String?, address: String?, url: String?

        for line in lines {
            if line.hasPrefix("N:") || line.hasPrefix("N;") {
                let parts = line.components(separatedBy: ":").last?.components(separatedBy: ";") ?? []
                lastName = parts.count > 0 ? parts[0] : ""
                firstName = parts.count > 1 ? parts[1] : ""
            } else if line.hasPrefix("FN:") {
                fullName = String(line.dropFirst(3))
            } else if line.hasPrefix("ORG:") {
                org = String(line.dropFirst(4))
            } else if line.hasPrefix("TITLE:") {
                title = String(line.dropFirst(6))
            } else if line.contains("TEL") && line.contains(":") {
                phone = line.components(separatedBy: ":").last
            } else if line.contains("EMAIL") && line.contains(":") {
                email = line.components(separatedBy: ":").last
            } else if line.hasPrefix("ADR") && line.contains(":") {
                let parts = line.components(separatedBy: ":").last?.components(separatedBy: ";") ?? []
                address = parts.filter { !$0.isEmpty }.joined(separator: ", ")
            } else if line.hasPrefix("URL:") {
                url = String(line.dropFirst(4))
            }
        }

        if fullName.isEmpty {
            fullName = [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
        }
        if fullName.isEmpty { fullName = "Контакт" }

        return ContactData(firstName: firstName, lastName: lastName, fullName: fullName, organization: org, title: title, phone: phone, email: email, address: address, url: url)
    }

    // MARK: - MeCard

    private static func parseMeCard(_ raw: String) -> ContactData {
        let name = extractField(raw, key: "N")?.replacingOccurrences(of: ",", with: " ") ?? "Контакт"
        let phone = extractField(raw, key: "TEL")
        let email = extractField(raw, key: "EMAIL")
        return ContactData(firstName: name, lastName: "", fullName: name, organization: nil, title: nil, phone: phone, email: email, address: nil, url: nil)
    }

    // MARK: - Calendar

    private static func parseCalendar(_ raw: String) -> CalendarData {
        let lines = raw.components(separatedBy: .newlines)
        var summary = "Событие", location: String?, description: String?, start: String?, end: String?
        for line in lines {
            if line.hasPrefix("SUMMARY:") { summary = String(line.dropFirst(8)) }
            else if line.hasPrefix("LOCATION:") { location = String(line.dropFirst(9)) }
            else if line.hasPrefix("DESCRIPTION:") { description = String(line.dropFirst(12)) }
            else if line.hasPrefix("DTSTART:") { start = String(line.dropFirst(8)) }
            else if line.hasPrefix("DTEND:") { end = String(line.dropFirst(6)) }
        }
        return CalendarData(summary: summary, location: location, description: description, startDate: start, endDate: end)
    }

    // MARK: - Crypto

    private static func parseCrypto(_ raw: String) -> CryptoData? {
        let prefixes = ["bitcoin:", "bitcoincash:", "ethereum:", "litecoin:", "monero:"]
        guard let prefix = prefixes.first(where: { raw.lowercased().hasPrefix($0) }) else { return nil }
        let currency = prefix.replacingOccurrences(of: ":", with: "").uppercased()
        let rest = String(raw.dropFirst(prefix.count))
        let parts = rest.components(separatedBy: "?")
        let address = parts[0]
        var amount: String?
        if parts.count > 1 {
            let params = parts[1].components(separatedBy: "&")
            for p in params {
                if p.hasPrefix("amount=") { amount = String(p.dropFirst(7)) }
            }
        }
        return CryptoData(currency: currency, address: address, amount: amount, label: nil)
    }

    // MARK: - Helpers

    private static func extractField(_ raw: String, key: String) -> String? {
        let pattern = "\(key):(.*?);"
        if let range = raw.range(of: pattern, options: .regularExpression) {
            let match = String(raw[range])
            return String(match.dropFirst(key.count + 1).dropLast())
        }
        return nil
    }

    private static func shortenAddress(_ addr: String) -> String {
        guard addr.count > 16 else { return addr }
        return "\(addr.prefix(8))...\(addr.suffix(6))"
    }
}
