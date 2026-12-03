#if DEBUG
import AVFoundation
import UIKit

/// DEBUG only. Writes what the cameras on this device report to
/// `Documents/camera-capabilities.json`, so device facts are read, not assumed (R1, D-015).
/// Pull it with `xcrun devicectl device copy from` (DEVELOPMENT_LOG, Session 8).
nonisolated enum CapabilityReport {
    static func write() {
        let types: [AVCaptureDevice.DeviceType] = [
            .builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera,
            .builtInUltraWideCamera, .builtInTelephotoCamera, .builtInTrueDepthCamera, .builtInLiDARDepthCamera,
        ]
        let devices = AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: .video, position: .unspecified).devices
        let report: [String: Any] = [
            "generatedAt": ISO8601DateFormatter().string(from: Date()),
            "systemVersion": ProcessInfo.processInfo.operatingSystemVersionString,
            "cameraAuthorization": AVCaptureDevice.authorizationStatus(for: .video).rawValue,
            "hasLiDAR": CameraCatalog.hasLiDAR,
            "supportsCameraControl": AVCaptureSession().supportsControls,  // D-111: Camera Control hardware
            "devices": devices.map(describe),
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]),
              let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        try? data.write(to: folder.appending(path: "camera-capabilities.json"), options: .atomic)
    }

    private static func describe(_ device: AVCaptureDevice) -> [String: Any] {
        let dimensions = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        return [
            "name": device.localizedName,
            "type": device.deviceType.rawValue,
            "position": device.position.rawValue,
            "isVirtual": device.isVirtualDevice,
            "constituents": device.constituentDevices.map(\.deviceType.rawValue),
            "switchOverZoomFactors": device.virtualDeviceSwitchOverVideoZoomFactors.map(\.doubleValue),
            "displayZoomMultiplier": device.displayVideoZoomFactorMultiplier,
            "minAvailableZoom": device.minAvailableVideoZoomFactor,
            "maxAvailableZoom": device.maxAvailableVideoZoomFactor,
            "systemRecommendedZoomRange": device.activeFormat.systemRecommendedVideoZoomRange
                .map { "\($0.lowerBound)-\($0.upperBound)" } ?? "none",
            "appZoomRange": "\(CameraCatalog.zoomRange(of: device))",  // what the app offers (D-105, D-109)
            "activeFormatSize": "\(dimensions.width)x\(dimensions.height)",
            "activeFormatMaxZoom": device.activeFormat.videoMaxZoomFactor,
            "upscaleThreshold": device.activeFormat.videoZoomFactorUpscaleThreshold,
            "secondaryNativeZoomFactors": device.activeFormat.secondaryNativeResolutionZoomFactors.map { Double($0) },
            "formatCount": device.formats.count,
            "hasTorch": device.hasTorch,
            "minimumFocusDistanceMM": device.minimumFocusDistance,
            "formats": CameraCatalog.formats(of: device).map { info in
                "\(info.width)x\(info.height) \(Int(info.minFrameRate))-\(Int(info.maxFrameRate))fps "
                    + "color=\(info.colorModes.map(\.label).joined(separator: "/")) binned=\(info.isBinned)"
            },
        ]
    }
}
#endif
