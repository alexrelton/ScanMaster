import SwiftUI
import UIKit
import Contacts
import ContactsUI
import EventKit
import NetworkExtension

struct ActionRouter {

    static func primaryAction(for content: QRContent) -> String {
        switch content.type {
        case .url: "Открыть в браузере"
        case .wifi: "Подключиться"
        case .contact: "Добавить в контакты"
        case .phone: "Позвонить"
        case .sms: "Отправить SMS"
        case .email: "Написать письмо"
        case .geo: "Открыть на карте"
        case .calendar: "Добавить событие"
        case .crypto: "Открыть кошелёк"
        case .text: "Копировать"
        }
    }

    static func executePrimary(_ content: QRContent) {
        switch content.type {
        case .url:
            openURL(content.rawValue)
        case .wifi:
            connectWiFi(content)
        case .contact:
            addContact(content)
        case .phone:
            if let number = content.details["phone"] {
                openURL("tel:\(number)")
            }
        case .sms:
            if let number = content.details["phone"] {
                openURL("sms:\(number)")
            }
        case .email:
            if let email = content.details["email"] {
                openURL("mailto:\(email)")
            }
        case .geo:
            if let coords = content.details["coords"] {
                openURL("https://maps.apple.com/?q=\(coords)")
            }
        case .calendar:
            addCalendarEvent(content)
        case .crypto:
            openURL(content.rawValue)
        case .text:
            copyToClipboard(content.rawValue)
        }
    }

    static func copyToClipboard(_ text: String) {
        UIPasteboard.general.string = text
    }

    static func share(_ content: QRContent) {
        let text = content.rawValue
        let av = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let root = scene.windows.first?.rootViewController {
            root.present(av, animated: true)
        }
    }

    // MARK: - Private

    private static func openURL(_ string: String) {
        guard let url = URL(string: string) else { return }
        UIApplication.shared.open(url)
    }

    private static func connectWiFi(_ content: QRContent) {
        guard let ssid = content.details["ssid"] else { return }
        let password = content.details["password"] ?? ""
        let security = content.details["security"] ?? "WPA"

        let config: NEHotspotConfiguration
        if security.uppercased() == "NOPASS" || security.isEmpty {
            config = NEHotspotConfiguration(ssid: ssid)
        } else if security.uppercased() == "WEP" {
            config = NEHotspotConfiguration(ssid: ssid, passphrase: password, isWEP: true)
        } else {
            config = NEHotspotConfiguration(ssid: ssid, passphrase: password, isWEP: false)
        }

        NEHotspotConfigurationManager.shared.apply(config) { error in
            if let error = error {
                print("WiFi connection error: \(error.localizedDescription)")
            }
        }
    }

    private static func addContact(_ content: QRContent) {
        let contact = CNMutableContact()
        let name = content.details["name"] ?? content.displayTitle
        let parts = name.components(separatedBy: " ")
        contact.givenName = parts.first ?? ""
        contact.familyName = parts.dropFirst().joined(separator: " ")

        if let phone = content.details["phone"] {
            contact.phoneNumbers = [CNLabeledValue(label: CNLabelPhoneNumberMain, value: CNPhoneNumber(stringValue: phone))]
        }
        if let email = content.details["email"] {
            contact.emailAddresses = [CNLabeledValue(label: CNLabelWork, value: email as NSString)]
        }
        if let org = content.details["org"] {
            contact.organizationName = org
        }
        if let title = content.details["title"] {
            contact.jobTitle = title
        }

        let store = CNContactStore()
        let saveRequest = CNSaveRequest()
        saveRequest.add(contact, toContainerWithIdentifier: nil)
        try? store.execute(saveRequest)
    }

    private static func addCalendarEvent(_ content: QRContent) {
        let store = EKEventStore()
        store.requestFullAccessToEvents { granted, _ in
            guard granted else { return }
            let event = EKEvent(eventStore: store)
            event.title = content.displayTitle
            if let location = content.details["location"] {
                event.location = location
            }
            event.startDate = Date()
            event.endDate = Date().addingTimeInterval(3600)
            event.calendar = store.defaultCalendarForNewEvents
            try? store.save(event, span: .thisEvent)
        }
    }
}
