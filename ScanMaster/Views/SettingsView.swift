import SwiftUI
import SwiftData

struct SettingsView: View {
    @AppStorage("soundEnabled") private var soundEnabled = true
    @AppStorage("hapticEnabled") private var hapticEnabled = true
    @AppStorage("autofocusEnabled") private var autofocusEnabled = true
    @AppStorage("autoTorchEnabled") private var autoTorchEnabled = false
    @AppStorage("urlCheckEnabled") private var urlCheckEnabled = true
    @AppStorage("urlPreviewEnabled") private var urlPreviewEnabled = true

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var records: [ScanRecord]

    @State private var showClearConfirm = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                List {
                    // Scanner
                    Section("Сканер") {
                        settingToggle("Звук при скане", icon: "speaker.wave.2.fill", isOn: $soundEnabled)
                        settingToggle("Вибрация", icon: "iphone.radiowaves.left.and.right", isOn: $hapticEnabled)
                        settingToggle("Автофокус", icon: "camera.metering.center.weighted", isOn: $autofocusEnabled)
                        settingToggle("Авто-фонарик", icon: "flashlight.on.fill", isOn: $autoTorchEnabled)
                    }
                    .listRowBackground(Color.cardBg)

                    // Security
                    Section("Безопасность") {
                        settingToggle("Проверка URL", icon: "checkmark.shield.fill", isOn: $urlCheckEnabled)
                        settingToggle("Предпросмотр ссылок", icon: "eye.fill", isOn: $urlPreviewEnabled)
                    }
                    .listRowBackground(Color.cardBg)

                    // Data
                    Section("Данные") {
                        HStack {
                            Label("Всего сканирований", systemImage: "number")
                            Spacer()
                            Text("\(records.count)")
                                .foregroundColor(.secondary)
                        }

                        Button(role: .destructive) {
                            showClearConfirm = true
                        } label: {
                            Label("Очистить историю", systemImage: "trash")
                        }
                    }
                    .listRowBackground(Color.cardBg)

                    // About
                    Section("О приложении") {
                        HStack {
                            Label("Версия", systemImage: "info.circle")
                            Spacer()
                            Text("1.0.0")
                                .foregroundColor(.secondary)
                        }
                        HStack {
                            Label("Язык", systemImage: "globe")
                            Spacer()
                            Text("Русский")
                                .foregroundColor(.secondary)
                        }
                    }
                    .listRowBackground(Color.cardBg)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Готово") { dismiss() }
                }
            }
            .alert("Очистить историю?", isPresented: $showClearConfirm) {
                Button("Отмена", role: .cancel) {}
                Button("Очистить", role: .destructive) {
                    clearHistory()
                }
            } message: {
                Text("Все \(records.count) записей будут удалены. Это действие нельзя отменить.")
            }
        }
    }

    private func settingToggle(_ label: String, icon: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Label(label, systemImage: icon)
        }
        .tint(.accentPurple)
    }

    private func clearHistory() {
        for record in records {
            modelContext.delete(record)
        }
    }
}
