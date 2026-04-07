import AVFoundation
import UIKit

protocol CameraScannerDelegate: AnyObject {
    func didDetectCodes(_ codes: [String])
}

class CameraScanner: NSObject, ObservableObject {
    let session = AVCaptureSession()
    weak var delegate: CameraScannerDelegate?

    @Published var isRunning = false
    @Published var isTorchOn = false

    private let metadataOutput = AVCaptureMetadataOutput()
    private let sessionQueue = DispatchQueue(label: "scanmaster.camera")
    private var lastDetectionTime = Date.distantPast
    private let detectionCooldown: TimeInterval = 0.5

    func configure() {
        sessionQueue.async { [weak self] in
            self?.setupSession()
        }
    }

    func startScanning() {
        sessionQueue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
            DispatchQueue.main.async { self.isRunning = true }
        }
    }

    func stopScanning() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
            DispatchQueue.main.async { self.isRunning = false }
        }
    }

    func toggleTorch() {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        try? device.lockForConfiguration()
        device.torchMode = device.torchMode == .on ? .off : .on
        isTorchOn = device.torchMode == .on
        device.unlockForConfiguration()
    }

    // MARK: - Private

    private func setupSession() {
        session.beginConfiguration()
        session.sessionPreset = .high

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }

        session.addInput(input)

        // Enable auto-focus
        if device.isFocusModeSupported(.continuousAutoFocus) {
            try? device.lockForConfiguration()
            device.focusMode = .continuousAutoFocus
            device.unlockForConfiguration()
        }

        guard session.canAddOutput(metadataOutput) else {
            session.commitConfiguration()
            return
        }

        session.addOutput(metadataOutput)
        metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
        metadataOutput.metadataObjectTypes = [
            .qr, .ean8, .ean13, .pdf417, .aztec, .dataMatrix,
            .code128, .code39, .code93, .upce, .itf14
        ]

        session.commitConfiguration()
    }
}

extension CameraScanner: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(_ output: AVCaptureMetadataOutput,
                       didOutput metadataObjects: [AVMetadataObject],
                       from connection: AVCaptureConnection) {
        let now = Date()
        guard now.timeIntervalSince(lastDetectionTime) > detectionCooldown else { return }
        lastDetectionTime = now

        let codes = metadataObjects
            .compactMap { $0 as? AVMetadataMachineReadableCodeObject }
            .compactMap { $0.stringValue }

        guard !codes.isEmpty else { return }
        delegate?.didDetectCodes(codes)
    }
}
