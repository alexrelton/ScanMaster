import SwiftUI
import SwiftData

@main
struct ScanMasterApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [ScanRecord.self, GeneratedCode.self])
    }
}
