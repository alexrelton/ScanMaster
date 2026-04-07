import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \ScanRecord.scannedAt, order: .reverse) private var records: [ScanRecord]
    @Environment(\.modelContext) private var modelContext

    @State private var searchText = ""
    @State private var activeFilter: QRContentType?
    @State private var showFavoritesOnly = false
    @State private var showSettings = false

    var onSelect: (QRContent) -> Void

    private var filteredRecords: [ScanRecord] {
        records.filter { record in
            if showFavoritesOnly && !record.isFavorite { return false }
            if let filter = activeFilter, record.type != filter { return false }
            if !searchText.isEmpty {
                return record.displayTitle.localizedCaseInsensitiveContains(searchText) ||
                       record.rawContent.localizedCaseInsensitiveContains(searchText)
            }
            return true
        }
    }

    private var groupedRecords: [(String, [ScanRecord])] {
        let grouped = Dictionary(grouping: filteredRecords) { record in
            dateGroupLabel(record.scannedAt)
        }
        let order = ["Сегодня", "Вчера"]
        return grouped.sorted { a, b in
            let ai = order.firstIndex(of: a.key) ?? 99
            let bi = order.firstIndex(of: b.key) ?? 99
            if ai != bi { return ai < bi }
            return a.key > b.key
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                if records.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            // Search
                            HStack {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.secondary)
                                TextField("Поиск по истории...", text: $searchText)
                                    .foregroundColor(.primary)
                            }
                            .padding(12)
                            .background(Color.bgTertiary)
                            .cornerRadius(12)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 12)

                            // Filter chips
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    filterChip("Все", active: activeFilter == nil && !showFavoritesOnly) {
                                        activeFilter = nil
                                        showFavoritesOnly = false
                                    }
                                    filterChip("⭐ Избранное", active: showFavoritesOnly) {
                                        showFavoritesOnly.toggle()
                                        activeFilter = nil
                                    }
                                    ForEach([QRContentType.url, .wifi, .contact, .crypto], id: \.self) { type in
                                        filterChip("\(Image(systemName: type.icon)) \(type.label)", active: activeFilter == type) {
                                            activeFilter = activeFilter == type ? nil : type
                                            showFavoritesOnly = false
                                        }
                                    }
                                }
                                .padding(.horizontal, 20)
                            }
                            .padding(.bottom, 16)

                            // Records grouped by date
                            ForEach(groupedRecords, id: \.0) { group, items in
                                VStack(alignment: .leading, spacing: 10) {
                                    Text(group)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.secondary)
                                        .textCase(.uppercase)
                                        .tracking(1)
                                        .padding(.horizontal, 20)
                                        .padding(.top, 8)

                                    ForEach(items) { record in
                                        HistoryCard(record: record) {
                                            let content = QRParser.parse(record.rawContent)
                                            onSelect(content)
                                        } onToggleFavorite: {
                                            record.isFavorite.toggle()
                                        }
                                    }
                                    .padding(.horizontal, 20)
                                }
                                .padding(.bottom, 16)
                            }

                            Spacer(minLength: 100)
                        }
                        .padding(.top, 8)
                    }
                }
            }
            .navigationTitle("История")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .presentationBackground(Color.bgPrimary)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "qrcode.viewfinder")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.3))
            Text("История пуста")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.secondary)
            Text("Отсканированные QR-коды\nпоявятся здесь")
                .font(.system(size: 14))
                .foregroundColor(.secondary.opacity(0.6))
                .multilineTextAlignment(.center)
        }
    }

    private func filterChip(_ label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(active ? Color.accentPurple.opacity(0.2) : Color.bgTertiary)
                .foregroundColor(active ? .accentPurpleLight : .secondary)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(active ? Color.accentPurple : .clear, lineWidth: 1)
                )
        }
    }

    private func dateGroupLabel(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Сегодня" }
        if Calendar.current.isDateInYesterday(date) { return "Вчера" }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "ru_RU")
        fmt.dateFormat = "d MMMM"
        return fmt.string(from: date)
    }
}

struct HistoryCard: View {
    let record: ScanRecord
    let onTap: () -> Void
    let onToggleFavorite: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                // Icon
                Image(systemName: record.type.icon)
                    .font(.system(size: 18))
                    .frame(width: 44, height: 44)
                    .background(iconBgColor.opacity(0.15))
                    .cornerRadius(12)
                    .foregroundColor(iconBgColor)

                // Info
                VStack(alignment: .leading, spacing: 3) {
                    Text(record.displayTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    HStack(spacing: 4) {
                        Text(timeString)
                        Text("•")
                        Text(record.type.label)
                        if let sub = record.displaySubtitle {
                            Text("•")
                            Text(sub)
                        }
                    }
                    .font(.system(size: 12))
                    .foregroundColor(.secondary.opacity(0.6))
                }

                Spacer()

                // Favorite
                Button(action: onToggleFavorite) {
                    Image(systemName: record.isFavorite ? "star.fill" : "star")
                        .font(.system(size: 14))
                        .foregroundColor(record.isFavorite ? .yellow : .secondary.opacity(0.3))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .background(Color.cardBg)
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }

    private var iconBgColor: Color {
        switch record.type {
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

    private var timeString: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm"
        return fmt.string(from: record.scannedAt)
    }
}
