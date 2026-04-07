import SwiftUI

extension Color {
    static let accentPurple = Color(red: 108/255, green: 92/255, blue: 231/255)
    static let accentPurpleLight = Color(red: 162/255, green: 155/255, blue: 254/255)
    static let scanGreen = Color(red: 0, green: 210/255, blue: 106/255)
    static let scanRed = Color(red: 255/255, green: 71/255, blue: 87/255)
    static let scanOrange = Color(red: 255/255, green: 165/255, blue: 2/255)
    static let scanBlue = Color(red: 74/255, green: 144/255, blue: 217/255)
    static let scanCyan = Color(red: 0, green: 210/255, blue: 211/255)

    static let bgPrimary = Color(red: 10/255, green: 10/255, blue: 26/255)
    static let bgSecondary = Color(red: 18/255, green: 18/255, blue: 42/255)
    static let bgTertiary = Color(red: 26/255, green: 26/255, blue: 62/255)
    static let cardBg = Color(red: 30/255, green: 30/255, blue: 63/255)
}

extension ShapeStyle where Self == Color {
    static var chipURL: Color { .scanBlue }
    static var chipWifi: Color { .scanGreen }
    static var chipContact: Color { .accentPurple }
    static var chipCrypto: Color { .scanOrange }
    static var chipText: Color { .gray }
    static var chipPhone: Color { .scanCyan }
    static var chipEmail: Color { .scanRed }
    static var chipGeo: Color { .scanRed }
    static var chipCalendar: Color { .scanOrange }
}
