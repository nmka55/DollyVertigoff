import AVFoundation
import SwiftUI
import UIKit

/// Touches on the camera image, in the preview's own coordinates plus the matching device
/// point of interest ((0,0) top-left, (1,1) bottom-right).
struct PreviewTouchHandlers {
    var tap: (CGPoint, CGPoint) -> Void = { _, _ in }
    var longPress: (CGPoint, CGPoint) -> Void = { _, _ in }
    /// Vertical one-finger drag for exposure: translation in points and the gesture state.
    /// Returns true when it used the drag (a focus point is active).
    var exposureDrag: (CGFloat, UIGestureRecognizer.State) -> Bool = { _, _ in false }
    /// A quick upward or downward swipe that exposure did not use (D-087).
    var swipeUp: () -> Void = {}
    var swipeDown: () -> Void = {}
    /// Pinch scale relative to the start, and the gesture state.
    var pinch: (CGFloat, UIGestureRecognizer.State) -> Void = { _, _ in }
    var previewAngle: (CGFloat) -> Void = { _ in }
    /// The preview's width in screen pixels, for drawing the outline at screen resolution.
    var previewPixelWidth: (CGFloat) -> Void = { _ in }
}

/// A UIView backed by `AVCaptureVideoPreviewLayer`. SwiftUI cannot host layers directly,
/// so Apple's AVCam sample uses the same approach ([S-11]). Gestures are UIKit recognizers
/// so tap, press-and-hold, drag and pinch are told apart natively (D-081).
final class PreviewUIView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer {
        // The backing layer is always this type, because `layerClass` says so.
        layer as! AVCaptureVideoPreviewLayer
    }

    var handlers = PreviewTouchHandlers()
    private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
    private var rotationObservation: NSKeyValueObservation?
    private(set) var cameraID: String?
    private var dragUsedForExposure = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(handleHold(_:)))
        hold.minimumPressDuration = 0.6
        let drag = UIPanGestureRecognizer(target: self, action: #selector(handleDrag(_:)))
        drag.maximumNumberOfTouches = 1
        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        [tap, hold, drag, pinch].forEach(addGestureRecognizer)
    }

    required init?(coder: NSCoder) { fatalError("Not used from storyboards") }

    override func layoutSubviews() {
        super.layoutSubviews()
        handlers.previewPixelWidth(bounds.width * traitCollection.displayScale)
    }

    private func devicePoint(_ point: CGPoint) -> CGPoint {
        previewLayer.captureDevicePointConverted(fromLayerPoint: point)
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: self)
        handlers.tap(point, devicePoint(point))
    }

    @objc private func handleHold(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        let point = gesture.location(in: self)
        handlers.longPress(point, devicePoint(point))
    }

    @objc private func handleDrag(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: self)
        if gesture.state == .began { dragUsedForExposure = false }
        if handlers.exposureDrag(translation.y, gesture.state) { dragUsedForExposure = true }
        guard gesture.state == .ended, !dragUsedForExposure else { return }
        // A swipe: mostly vertical, far enough and fast enough.
        let velocity = gesture.velocity(in: self)
        guard abs(translation.y) > 50, abs(translation.y) > abs(translation.x) * 1.5, abs(velocity.y) > 300 else { return }
        if translation.y < 0 { handlers.swipeUp() } else { handlers.swipeDown() }
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        handlers.pinch(gesture.scale, gesture.state)
    }

    /// Keeps the preview upright for the given camera.
    func attach(cameraID: String?) {
        guard cameraID != self.cameraID else { return }
        self.cameraID = cameraID
        rotationObservation = nil
        rotationCoordinator = nil
        guard let cameraID, let device = AVCaptureDevice(uniqueID: cameraID) else { return }
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: previewLayer)
        rotationCoordinator = coordinator
        applyPreviewRotation(coordinator.videoRotationAngleForHorizonLevelPreview)
        // Apple: this property "delivers updates on the main queue".
        rotationObservation = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.new]) { [weak self] coordinator, _ in
            let angle = coordinator.videoRotationAngleForHorizonLevelPreview
            MainActor.assumeIsolated { self?.applyPreviewRotation(angle) }
        }
    }

    private func applyPreviewRotation(_ angle: CGFloat) {
        handlers.previewAngle(angle)
        guard let connection = previewLayer.connection, connection.isVideoRotationAngleSupported(angle) else { return }
        connection.videoRotationAngle = angle
    }
}

/// The live camera image. Aspect-fit, so the framing matches the recorded video.
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    let cameraID: String?
    let handlers: PreviewTouchHandlers

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.backgroundColor = .black
        view.handlers = handlers
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspect
        view.attach(cameraID: cameraID)
        return view
    }

    func updateUIView(_ view: PreviewUIView, context: Context) {
        view.handlers = handlers
        view.attach(cameraID: cameraID)
    }
}
