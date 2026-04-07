import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var scanResult: QRContent?
    @State private var showResult = false

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                ScannerView(scanResult: $scanResult, showResult: $showResult)
                    .tag(0)

                HistoryView(onSelect: { content in
                    scanResult = content
                    showResult = true
                    selectedTab = 0
                })
                .tag(1)

                CreateView()
                    .tag(2)
            }
            .tabViewStyle(.automatic)
            .tint(Color.accentPurple)

            // Custom tab bar
            CustomTabBar(selectedTab: $selectedTab)
        }
        .ignoresSafeArea(.keyboard)
        .preferredColorScheme(.dark)
    }
}

struct CustomTabBar: View {
    @Binding var selectedTab: Int

    var body: some View {
        HStack {
            tabItem(icon: "viewfinder", label: "Сканер", index: 0)
            tabItem(icon: "clock.arrow.circlepath", label: "История", index: 1)
            tabItem(icon: "plus.viewfinder", label: "Создать", index: 2)
        }
        .padding(.top, 10)
        .padding(.bottom, 20)
        .background(.ultraThinMaterial)
    }

    private func tabItem(icon: String, label: String, index: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedTab = index
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                Text(label)
                    .font(.system(size: 10, weight: .medium))
            }
            .frame(maxWidth: .infinity)
            .foregroundColor(selectedTab == index ? .accentPurple : .gray.opacity(0.5))
        }
    }
}

#Preview {
    ContentView()
}
