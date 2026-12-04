import AVFoundation

nonisolated enum CameraPosition: String, Sendable {
    case back, front

    var avPosition: AVCaptureDevice.Position {
        switch self {
        case .back: .back
        case .front: .front
        }
    }
}

/// What the app needs to know about the active camera, read from the device (D-015).
nonisolated struct CameraDescriptor: Equatable, Sendable {
    let uniqueID: String
    let position: CameraPosition
    let deviceType: String
    let switchOverFactors: [Double]
    let displayMultiplier: Double
    let zoomRange: ClosedRange<Double>
    let secondaryNativeFactors: [Double]
    let hasTorch: Bool
    /// Above this zoom the active format is upscaled, which lowers quality [S-08].
    let upscaleThreshold: Double

    var zoomPresets: [ZoomPreset] {
        ZoomPresets.make(
            switchOverFactors: switchOverFactors,
            secondaryNativeFactors: secondaryNativeFactors,
            displayMultiplier: displayMultiplier,
            zoomRange: zoomRange
        )
    }
}

/// Finds the cameras. Multi-lens ("virtual") cameras come first on the back, so lens
/// switching is available (RESEARCH §6.1, §6.3).
nonisolated enum CameraCatalog {
    static let backPreference: [AVCaptureDevice.DeviceType] = [
        .builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera,
    ]
    static let frontPreference: [AVCaptureDevice.DeviceType] = [
        .builtInWideAngleCamera, .builtInTrueDepthCamera,
    ]

    static func bestDevice(for position: CameraPosition) -> AVCaptureDevice? {
        let preference = position == .back ? backPreference : frontPreference
        let devices = AVCaptureDevice.DiscoverySession(
            deviceTypes: preference, mediaType: .video, position: position.avPosition
        ).devices
        for type in preference {
            if let device = devices.first(where: { $0.deviceType == type }) { return device }
        }
        return nil
    }

    // MARK: Lenses (D-129)

    /// The lenses of the back camera when it has more than one; empty otherwise (single-lens
    /// phones such as the iPhone 17e, and the selfie camera, get no lens choice).
    static func lensOptions() -> [LensOption] {
        guard let camera = bestDevice(for: .back), camera.isVirtualDevice else { return [] }
        return LensMath.options(
            kinds: camera.constituentDevices.map { lensKind($0.deviceType) },
            displayMultiplier: Double(camera.displayVideoZoomFactorMultiplier),
            switchOverFactors: camera.virtualDeviceSwitchOverVideoZoomFactors.map(\.doubleValue)
        )
    }

    /// The one physical lens behind a choice, taken from the multi-lens camera.
    static func lensDevice(_ choice: LensChoice) -> AVCaptureDevice? {
        guard choice != .auto, let camera = bestDevice(for: .back), camera.isVirtualDevice else { return nil }
        return camera.constituentDevices.first { lensKind($0.deviceType) == choice }
    }

    static func lensKind(_ type: AVCaptureDevice.DeviceType) -> LensChoice? {
        switch type {
        case .builtInUltraWideCamera: .ultraWide
        case .builtInWideAngleCamera: .wide
        case .builtInTelephotoCamera: .telephoto
        default: nil
        }
    }

    static var hasAnyCamera: Bool {
        bestDevice(for: .back) != nil || bestDevice(for: .front) != nil
    }

    /// Whether this device has a LiDAR camera (D-023). Detected, never assumed from the model.
    static var hasLiDAR: Bool {
        !AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInLiDARDepthCamera], mediaType: .video, position: .back
        ).devices.isEmpty
    }

    /// Every capture format the device offers, for the format lists (D-034).
    static func formats(of device: AVCaptureDevice) -> [FormatInfo] {
        device.formats.enumerated().compactMap { index, format in
            guard CMFormatDescriptionGetMediaType(format.formatDescription) == kCMMediaType_Video else { return nil }
            let size = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
            let ranges = format.videoSupportedFrameRateRanges
            guard let minRate = ranges.map(\.minFrameRate).min(), let maxRate = ranges.map(\.maxFrameRate).max() else { return nil }
            return FormatInfo(
                index: index,
                width: Int(size.width),
                height: Int(size.height),
                minFrameRate: minRate,
                maxFrameRate: maxRate,
                colorModes: format.supportedColorSpaces.compactMap { ColorMode(rawValue: $0.rawValue) },
                isBinned: format.isVideoBinned
            )
        }
    }

    /// The zoom range the app offers: what the camera allows, capped at Apple's recommended
    /// range for the active format, as the Camera app does (D-105, [S-42]). `lensMultiplier`:
    /// for one lens used alone, the zoom it is labelled with (D-129).
    static func zoomRange(of device: AVCaptureDevice, lensMultiplier: Double? = nil) -> ClosedRange<Double> {
        let lower = Double(device.minAvailableVideoZoomFactor)
        var upper = Double(device.maxAvailableVideoZoomFactor)
        if let cap = recommendedMaximum(for: device, lensMultiplier: lensMultiplier) {
            upper = min(upper, cap)
        }
        return lower...max(lower, upper)
    }

    /// Apple's recommended maximum for the active format. A selfie camera without one stops at
    /// the back camera's limit for the same size (D-109, [S-46]). `nil` when neither has one.
    static func recommendedMaximum(for device: AVCaptureDevice, lensMultiplier: Double? = nil) -> Double? {
        let own = device.activeFormat.systemRecommendedVideoZoomRange.map { Double($0.upperBound) }
        // The back camera's limit also caps one back lens used alone (D-133) and a selfie
        // camera without its own recommendation (D-109).
        let usesBackLimit = lensMultiplier != nil || (device.position == .front && own == nil)
        guard usesBackLimit, let back = bestDevice(for: .back), back.uniqueID != device.uniqueID,
              let backMaximum = matchingRecommendedMaximum(on: back, like: device.activeFormat) else { return own }
        let cameraApp = ZoomCap.matchingShownZoom(
            backMaximum: backMaximum,
            backDisplayMultiplier: Double(back.displayVideoZoomFactorMultiplier),
            displayMultiplier: lensMultiplier ?? Double(device.displayVideoZoomFactorMultiplier)
        )
        return ZoomCap.lensAloneMaximum(own: own, cameraApp: cameraApp)
    }

    /// The back camera's recommended maximum for the formats most like `active` (same size,
    /// frame rate, not binned), taking the lowest so the cap is never looser (B-03).
    private static func matchingRecommendedMaximum(on back: AVCaptureDevice, like active: AVCaptureDevice.Format) -> Double? {
        let size = CMVideoFormatDescriptionGetDimensions(active.formatDescription)
        let sameSize = back.formats.filter {
            let other = CMVideoFormatDescriptionGetDimensions($0.formatDescription)
            return other.width == size.width && other.height == size.height
        }
        let sameRate = sameSize.filter { abs(topFrameRate($0) - topFrameRate(active)) < 0.5 }
        let candidates = sameRate.isEmpty ? sameSize : sameRate
        let unbinned = candidates.filter { !$0.isVideoBinned }
        let maximum = (unbinned.isEmpty ? candidates : unbinned)
            .compactMap { $0.systemRecommendedVideoZoomRange?.upperBound }.min()
            ?? back.activeFormat.systemRecommendedVideoZoomRange?.upperBound
        return maximum.map { Double($0) }
    }

    private static func topFrameRate(_ format: AVCaptureDevice.Format) -> Double {
        format.videoSupportedFrameRateRanges.map(\.maxFrameRate).max() ?? 0
    }

    /// `lensMultiplier`: for one lens used alone, the zoom it is labelled with, worked out
    /// from the multi-lens camera, so its buttons read 5× rather than 1× (D-129).
    static func descriptor(for device: AVCaptureDevice, position: CameraPosition, lensMultiplier: Double? = nil) -> CameraDescriptor {
        CameraDescriptor(
            uniqueID: device.uniqueID,
            position: position,
            deviceType: device.deviceType.rawValue,
            switchOverFactors: device.virtualDeviceSwitchOverVideoZoomFactors.map(\.doubleValue),
            displayMultiplier: lensMultiplier ?? Double(device.displayVideoZoomFactorMultiplier),
            zoomRange: zoomRange(of: device, lensMultiplier: lensMultiplier),
            secondaryNativeFactors: device.activeFormat.secondaryNativeResolutionZoomFactors.map { Double($0) },
            hasTorch: device.hasTorch,
            upscaleThreshold: Double(device.activeFormat.videoZoomFactorUpscaleThreshold)
        )
    }
}
