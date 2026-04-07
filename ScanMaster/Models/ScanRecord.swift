import Foundation
import SwiftData

@Model
final class ScanRecord {
    var rawContent: String
    var contentType: String
    var displayTitle: String
    var displaySubtitle: String?
    var isFavorite: Bool
    var scannedAt: Date
    var source: String // "camera", "gallery", "batch"

    init(rawContent: String, contentType: QRContentType, displayTitle: String, displaySubtitle: String? = nil, source: String = "camera") {
        self.rawContent = rawContent
        self.contentType = contentType.rawValue
        self.displayTitle = displayTitle
        self.displaySubtitle = displaySubtitle
        self.isFavorite = false
        self.scannedAt = Date()
        self.source = source
    }

    var type: QRContentType {
        QRContentType(rawValue: contentType) ?? .text
    }
}

@Model
final class GeneratedCode {
    var content: String
    var contentType: String
    var label: String?
    var createdAt: Date

    init(content: String, contentType: QRContentType, label: String? = nil) {
        self.content = content
        self.contentType = contentType.rawValue
        self.label = label
        self.createdAt = Date()
    }
}
