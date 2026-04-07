import SwiftUI
import SwiftData
import AVFoundation

struct ScannerView: View {
    @Binding var scanResult: QRContent?
    @Binding var showResult: Bool

    @StateObject private var scanner = CameraScanner()
    @Environment(\.modelContext) private var modelContext

    @State private var showSuccess = false
    @State private var batchMode = false
    @State private var batchCount = 0
    @State private var batchResults: [QRContent] = []
    @State private var detectionTime: Int = 0
    @State private var viewfinderFound = false

    var body: some View {
        ZStack {
            // Camera
            CameraPreview(session: scanner.session)
                .ignoresSafeArea()

            // Dimming overlay with cutout
            GeometryReader { geo in
                let size: CGFloat = 260
                let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2 - 40)
                let rect = CGRect(x: center.x - size/2, y: center.y - size/2, width: size, height: size)

                Path { path in
                    path.addRect(geo.frame(in: .local))
                    path.addRoundedRect(in: rect, cornerSize: CGSize(width: 12, height: 12))
                }
                .fill(Color.black.opacity(0.5), style: FillStyle(eoFill: true))
                .ignoresSafeArea()
            }

            // Viewfinder
            ViewfinderShape(found: viewfinderFound)
                .offset(y: -40)

            // Success checkmark
            if showSuccess {
                Image(systemName: "checkmark")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 80, height: 80)
                    .background(Color.scanGreen)
                    .clipShape(Circle())
                    .offset(y: -40)
                    .transition(.scale.combined(with: .opacity))
            }

            // Hint text
            VStack {
                Spacer()
                Text(batchMode ? "Batch: \(batchCount) отсканировано" : (showResult ? "" : "Наведите камеру на QR-код"))
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.5))
                    .padding(.bottom, 260)
            }

            // Batch overlay
            if batchMode {
                VStack {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("\(batchCount)")
                                .font(.system(size: 24, weight: .heavy))
                            Text("кодов")
                                .font(.system(size: 13))
                                .opacity(0.8)
                        }
                        Spacer()
                        Button("Завершить") {
                            finishBatch()
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.white.opacity(0.2))
                        .cornerRadius(8)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Color.accentPurple.opacity(0.9))
                    Spacer()
                }
                .padding(.top, 60)
            }

            // Controls
            VStack {
                Spacer()
                HStack(spacing: 24) {
                    controlButton(icon: scanner.isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill",
                                  active: scanner.isTorchOn) {
                        scanner.toggleTorch()
                    }
                    controlButton(icon: "photo.on.rectangle", active: false) {
                        // Gallery import
                    }
                    controlButton(icon: "square.stack.3d.up", active: batchMode) {
                        batchMode.toggle()
                        if batchMode { batchCount = 0; batchResults = [] }
                    }
                }
                .padding(.bottom, 120)
            }
        }
        .onAppear {
            scanner.delegate = ScannerDelegateAdapter { codes in
                handleDetection(codes)
            }
            scanner.configure()
            scanner.startScanning()
        }
        .onDisappear {
            scanner.stopScanning()
        }
        .sheet(isPresented: $showResult) {
            if let result = scanResult {
                ResultSheet(content: result, onDismiss: {
                    showResult = false
                    scanResult = nil
                    scanner.startScanning()
                })
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.bgSecondary)
            }
        }
    }

    private func handleDetection(_ codes: [String]) {
        guard let first = codes.first else { return }

        let startTime = CFAbsoluteTimeGetCurrent()
        let content = QRParser.parse(first)
        let elapsed = Int((CFAbsoluteTimeGetCurrent() - startTime) * 1000)
        detectionTime = max(1, elapsed)

        // Haptic feedback
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()

        // Save to history
        let record = ScanRecord(
            rawContent: content.rawValue,
            contentType: content.type,
            displayTitle: content.displayTitle,
            displaySubtitle: content.displaySubtitle,
            source: batchMode ? "batch" : "camera"
        )
        modelContext.insert(record)

        if batchMode {
            batchCount += 1
            batchResults.append(content)
            showSuccessAnimation()
        } else {
            scanner.stopScanning()
            showSuccessAnimation {
                scanResult = content
                showResult = true
            }
        }
    }

    private func showSuccessAnimation(completion: (() -> Void)? = nil) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            showSuccess = true
            viewfinderFound = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation { showSuccess = false; viewfinderFound = false }
            completion?()
        }
    }

    private func finishBatch() {
        batchMode = false
        // Could show batch summary here
    }

    private func controlButton(icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .frame(width: 56, height: 56)
                .background(active ? Color.accentPurple.opacity(0.4) : .white.opacity(0.1))
                .clipShape(Circle())
                .overlay(Circle().stroke(active ? Color.accentPurple : .white.opacity(0.15), lineWidth: 1))
        }
        .foregroundColor(.white)
    }
}

// Bridge between CameraScanner delegate and SwiftUI
class ScannerDelegateAdapter: NSObject, CameraScannerDelegate {
    let handler: ([String]) -> Void
    init(handler: @escaping ([String]) -> Void) { self.handler = handler }
    func didDetectCodes(_ codes: [String]) { handler(codes) }
}

// MARK: - Viewfinder Shape

struct ViewfinderShape: View {
    let found: Bool

    var body: some View {
        ZStack {
            // Corner brackets
            ForEach(0..<4, id: \.self) { i in
                ViewfinderCorner()
                    .stroke(found ? Color.scanGreen : .white.opacity(0.85), lineWidth: 3)
                    .frame(width: 40, height: 40)
                    .rotationEffect(.degrees(Double(i) * 90))
                    .offset(cornerOffset(i))
            }

            // Scan line
            if !found {
                ScanLineView()
            }
        }
        .frame(width: 260, height: 260)
        .scaleEffect(found ? 1.05 : 1.0)
        .animation(.spring(response: 0.3), value: found)
    }

    private func cornerOffset(_ index: Int) -> CGSize {
        let d: CGFloat = 110
        switch index {
        case 0: return CGSize(width: -d, height: -d) // top-left
        case 1: return CGSize(width: d, height: -d)   // top-right
        case 2: return CGSize(width: d, height: d)     // bottom-right
        case 3: return CGSize(width: -d, height: d)    // bottom-left
        default: return .zero
        }
    }
}

struct ViewfinderCorner: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + 20))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + 4))
        path.addQuadCurve(to: CGPoint(x: rect.minX + 4, y: rect.minY),
                          control: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + 20, y: rect.minY))
        return path
    }
}

struct ScanLineView: View {
    @State private var offset: CGFloat = -120

    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(colors: [.clear, Color.accentPurpleLight.opacity(0.6), .clear],
                               startPoint: .leading, endPoint: .trailing)
            )
            .frame(width: 230, height: 2)
            .offset(y: offset)
            .onAppear {
                withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                    offset = 120
                }
            }
    }
}
