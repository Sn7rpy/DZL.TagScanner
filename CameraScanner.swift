import SwiftUI
import AVFoundation

struct ScannerView: UIViewControllerRepresentable {
    var isActive: Bool
    var onScan: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerViewController {
        let vc = ScannerViewController()
        vc.onScan = onScan
        vc.setActive(isActive)
        return vc
    }

    func updateUIViewController(_ vc: ScannerViewController, context: Context) {
        vc.onScan = onScan
        vc.setActive(isActive)
    }
}

final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onScan: ((String) -> Void)?

    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "scanner.session")
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var configured = false
    private var wantsActive = true
    private var pausedUntil = Date.distantPast

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configure()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        self.configure()
                    } else {
                        self.showMessage("Camera access is needed to scan.\nEnable it in Settings.")
                    }
                }
            }
        default:
            showMessage("Camera access is needed to scan.\nEnable it in Settings.")
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    deinit {
        let s = session
        sessionQueue.async { s.stopRunning() }
    }

    func setActive(_ active: Bool) {
        wantsActive = active
        updateRunning()
    }

    private func updateRunning() {
        guard configured else { return }
        let run = wantsActive
        sessionQueue.async { [session] in
            if run && !session.isRunning {
                session.startRunning()
            } else if !run && session.isRunning {
                session.stopRunning()
            }
        }
    }

    private func configure() {
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            showMessage("Camera unavailable.")
            return
        }
        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else {
            showMessage("Camera unavailable.")
            return
        }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(self, queue: .main)

        let wanted: [AVMetadataObject.ObjectType] = [
            .ean8, .ean13, .upce, .code39, .code39Mod43, .code93, .code128,
            .itf14, .interleaved2of5, .pdf417, .qr, .aztec, .dataMatrix
        ]
        output.metadataObjectTypes = wanted.filter { output.availableMetadataObjectTypes.contains($0) }

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.insertSublayer(layer, at: 0)
        previewLayer = layer

        configured = true
        updateRunning()
    }

    private func showMessage(_ text: String) {
        let label = UILabel()
        label.text = text
        label.textColor = .white
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)
        ])
    }

    // Only accept a barcode that crosses the vertical center line.
    func metadataOutput(_ output: AVCaptureMetadataOutput,
                        didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard wantsActive, Date() >= pausedUntil, let previewLayer else { return }
        let midX = previewLayer.bounds.midX

        for object in metadataObjects {
            guard let readable = object as? AVMetadataMachineReadableCodeObject,
                  let value = readable.stringValue,
                  let transformed = previewLayer.transformedMetadataObject(for: readable) else { continue }

            if transformed.bounds.minX <= midX && transformed.bounds.maxX >= midX {
                pausedUntil = Date().addingTimeInterval(0.75)
                onScan?(value)
                return
            }
        }
    }
}
