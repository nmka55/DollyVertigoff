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

    /// The zoom range the app offers: what the camera allows right now, capped at Apple's
    /// recommended range for the active format, the range the Camera app and the system zoom
    /// slider use (D-105, owner: "cap the maximum zoom"). Apple lists "Digital zoom up to 6x"
    /// for video on the iPhone 17e [S-42]; the device reports 123.75 as its raw maximum [S-40].
    static func zoomRange(of device: AVCaptureDevice) -> ClosedRange<Double> {
        let lower = Double(device.minAvailableVideoZoomFactor)
        var upper = Double(device.maxAvailableVideoZoomFactor)
        if let cap = recommendedMaximum(for: device) {
            upper = min(upper, cap)
        }
        return lower...max(lower, upper)
    }

    /// Apple's recommended maximum for the active format. The selfie camera has none on the
    /// iPhone 17e [S-46]; it then stops at the same shown zoom as the back camera, read from
    /// the back camera's format of the same size (owner, Q-39 → D-109). `nil` only when
    /// neither camera has a recommendation; then the camera's own limit applies.
    static func recommendedMaximum(for device: AVCaptureDevice) -> Double? {
        if let range = device.activeFormat.systemRecommendedVideoZoomRange {
            return Double(range.upperBound)
        }
        guard device.position == .front, let back = bestDevice(for: .back) else { return nil }
        // The back formats most like the selfie camera's: same size, then same top frame rate,
        // then not binned. High-frame-rate and binned formats can recommend much less (B-03).
        let active = device.activeFormat
        let size = CMVideoFormatDescriptionGetDimensions(active.formatDescription)
        let sameSize = back.formats.filter {
            let other = CMVideoFormatDescriptionGetDimensions($0.formatDescription)
            return other.width == size.width && other.height == size.height
        }
        let sameRate = sameSize.filter { abs(topFrameRate($0) - topFrameRate(active)) < 0.5 }
        let candidates = sameRate.isEmpty ? sameSize : sameRate
        let unbinned = candidates.filter { !$0.isVideoBinned }
        // The lowest of what is left, so the cap is never looser than the back camera's own.
        let backMaximum = (unbinned.isEmpty ? candidates : unbinned)
            .compactMap { $0.systemRecommendedVideoZoomRange?.upperBound }.min()
            ?? back.activeFormat.systemRecommendedVideoZoomRange?.upperBound
        guard let backMaximum else { return nil }
        return ZoomCap.matchingShownZoom(
            backMaximum: Double(backMaximum),
            backDisplayMultiplier: Double(back.displayVideoZoomFactorMultiplier),
            displayMultiplier: Double(device.displayVideoZoomFactorMultiplier)
        )
    }

    private static func topFrameRate(_ format: AVCaptureDevice.Format) -> Double {
        format.videoSupportedFrameRateRanges.map(\.maxFrameRate).max() ?? 0
    }

    static func descriptor(for device: AVCaptureDevice, position: CameraPosition) -> CameraDescriptor {
        CameraDescriptor(
            uniqueID: device.uniqueID,
            position: position,
            deviceType: device.deviceType.rawValue,
            switchOverFactors: device.virtualDeviceSwitchOverVideoZoomFactors.map(\.doubleValue),
            displayMultiplier: Double(device.displayVideoZoomFactorMultiplier),
            zoomRange: zoomRange(of: device),
            secondaryNativeFactors: device.activeFormat.secondaryNativeResolutionZoomFactors.map { Double($0) },
            hasTorch: device.hasTorch,
            upscaleThreshold: Double(device.activeFormat.videoZoomFactorUpscaleThreshold)
        )
    }
}
