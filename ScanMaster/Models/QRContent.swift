import Foundation

enum QRContentType: String, Codable, CaseIterable {
    case url
    case wifi
    case contact
    case phone
    case sms
    case email
    case geo
    case calendar
    case crypto
    case text

    var label: String {
        switch self {
        case .url: "URL"
        case .wifi: "WiFi"
        case .contact: "Контакт"
        case .phone: "Телефон"
        case .sms: "SMS"
        case .email: "Email"
        case .geo: "Геоточка"
        case .calendar: "Событие"
        case .crypto: "Крипто"
        case .text: "Текст"
        }
    }

    var icon: String {
        switch self {
        case .url: "link"
        case .wifi: "wifi"
        case .contact: "person.crop.circle"
        case .phone: "phone.fill"
        case .sms: "message.fill"
        case .email: "envelope.fill"
        case .geo: "mappin.and.ellipse"
        case .calendar: "calendar"
        case .crypto: "bitcoinsign.circle"
        case .text: "doc.text"
        }
    }

    var color: String {
        switch self {
        case .url: "scanBlue"
        case .wifi: "scanGreen"
        case .contact: "accentPurple"
        case .phone: "scanCyan"
        case .sms: "scanGreen"
        case .email: "scanRed"
        case .geo: "scanRed"
        case .calendar: "scanOrange"
        case .crypto: "scanOrange"
        case .text: "gray"
        }
    }
}

struct QRContent: Identifiable, Equatable {
    let id = UUID()
    let type: QRContentType
    let rawValue: String
    let displayTitle: String
    let displaySubtitle: String?
    let details: [String: String]

    static func == (lhs: QRContent, rhs: QRContent) -> Bool {
        lhs.id == rhs.id
    }
}

// WiFi parsed data
struct WiFiData {
    let ssid: String
    let password: String
    let security: String
    let hidden: Bool
}

// Contact parsed data
struct ContactData {
    let firstName: String
    let lastName: String
    let fullName: String
    let organization: String?
    let title: String?
    let phone: String?
    let email: String?
    let address: String?
    let url: String?
}

// Crypto parsed data
struct CryptoData {
    let currency: String
    let address: String
    let amount: String?
    let label: String?
}

// Calendar parsed data
struct CalendarData {
    let summary: String
    let location: String?
    let description: String?
    let startDate: String?
    let endDate: String?
}
