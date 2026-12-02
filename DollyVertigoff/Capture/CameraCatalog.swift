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

    static func descriptor(for device: AVCaptureDevice, position: CameraPosition) -> CameraDescriptor {
        CameraDescriptor(
            uniqueID: device.uniqueID,
            position: position,
            deviceType: device.deviceType.rawValue,
            switchOverFactors: device.virtualDeviceSwitchOverVideoZoomFactors.map(\.doubleValue),
            displayMultiplier: Double(device.displayVideoZoomFactorMultiplier),
            zoomRange: Double(device.minAvailableVideoZoomFactor)...Double(device.maxAvailableVideoZoomFactor),
            secondaryNativeFactors: device.activeFormat.secondaryNativeResolutionZoomFactors.map { Double($0) },
            hasTorch: device.hasTorch,
            upscaleThreshold: Double(device.activeFormat.videoZoomFactorUpscaleThreshold)
        )
    }
}
