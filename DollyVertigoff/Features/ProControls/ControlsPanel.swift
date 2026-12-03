import SwiftUI

/// The controls panel behind the six-dots button (D-042, D-052, D-096), copied from the
/// owner's iOS 27 Camera screenshots: a bottom card with a grabber and large round tiles.
/// Tapping a tile opens its card with a ‹ back button; FORMAT opened from the top bar's
/// "HD / 30" shows × instead. Only what the device offers is listed (D-015, D-034, D-079).
struct ControlsPanel: View {
    let model: CameraModel
    let rotation: Double
    /// Set when the panel is opened straight onto one card (FORMAT from the top bar).
    var startTile: Tile?
    let close: () -> Void
    @State private var tile: Tile?

    enum Tile: CaseIterable, Identifiable {
        case format, focus, exposure, whiteBalance, stabilization
        var id: Self { self }
    }

    init(model: CameraModel, rotation: Double, startTile: Tile? = nil, close: @escaping () -> Void) {
        self.model = model
        self.rotation = rotation
        self.startTile = startTile
        self.close = close
        _tile = State(initialValue: startTile)
    }

    var body: some View {
        Group {
            if let tile {
                CameraCard(
                    title: title(of: tile),
                    leading: startTile == nil ? .back({ self.tile = nil }) : .close(close)
                ) {
                    detail(for: tile)
                }
            } else {
                CameraCard(title: nil, showsGrabber: true) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 3), spacing: 22) {
                        ForEach(Tile.allCases) { item in
                            tileView(item)
                        }
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: tile)
    }

    // MARK: Tiles

    private func tileView(_ item: Tile) -> CircleTile {
        switch item {
        case .format:
            let text = model.formatSelection.map { FormatText.nameOverRate($0) } ?? Text(verbatim: "–")
            return CircleTile(caption: title(of: item), text: text, rotation: rotation) { tile = item }
        case .focus:
            return CircleTile(caption: title(of: item), systemImage: "scope", isActive: model.focus != .auto, rotation: rotation) { tile = item }
        case .exposure:
            return CircleTile(caption: title(of: item), systemImage: "plusminus", isActive: model.exposure != .auto(bias: 0), rotation: rotation) { tile = item }
        case .whiteBalance:
            return CircleTile(caption: title(of: item), systemImage: "thermometer.medium", isActive: model.whiteBalance != .auto, rotation: rotation) { tile = item }
        case .stabilization:
            let isOn = model.stabilization.map { $0 != .off } ?? false
            return CircleTile(caption: title(of: item), systemImage: "gyroscope", isActive: isOn, rotation: rotation) { tile = item }
        }
    }

    // MARK: Cards

    private func detail(for item: Tile) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            switch item {
            case .format: formatRows
            case .focus: focusRows
            case .exposure: exposureRows
            case .whiteBalance: whiteBalanceRows
            case .stabilization: stabilizationPicker
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// RESOLUTION, FRAME RATE, COLOR, CODEC in aligned columns, like the Camera app's FORMAT.
    @ViewBuilder private var formatRows: some View {
        let selection = model.formatSelection
        let sizes = FormatCatalog.resolutions(in: model.formats)
        CardOptionRow(
            label: Text("Resolution", comment: "Format card row: video resolution."),
            options: sizes.map { (id: "\($0.width)x\($0.height)", label: FormatText.resolutionName($0)) },
            selectedID: selection.map { "\($0.width)x\($0.height)" }
        ) { id in
            guard var new = selection, let size = sizes.first(where: { "\($0.width)x\($0.height)" == id }) else { return }
            new.width = size.width
            new.height = size.height
            Task { await model.selectFormat(new) }
        }
        let rates = selection.map {
            FormatCatalog.frameRates(for: Resolution(width: $0.width, height: $0.height), colorMode: $0.colorMode, in: model.formats)
        } ?? []
        CardOptionRow(
            label: Text("Frame Rate", comment: "Format card row: frames per second."),
            options: rates.map { (id: "\($0)", label: Text(verbatim: "\($0)")) },
            selectedID: selection.map { "\($0.frameRate)" }
        ) { id in
            guard var new = selection, let rate = Int(id) else { return }
            new.frameRate = rate
            Task { await model.selectFormat(new) }
        }
        let modes = selection.map {
            FormatCatalog.colorModes(for: Resolution(width: $0.width, height: $0.height), frameRate: $0.frameRate, in: model.formats)
        } ?? []
        CardOptionRow(
            label: Text("Color", comment: "Format card row: SDR, HDR or Log color."),
            options: modes.map { (id: "\($0.rawValue)", label: Text(verbatim: $0.label)) },
            selectedID: selection.map { "\($0.colorMode.rawValue)" }
        ) { id in
            guard var new = selection, let raw = Int(id), let mode = ColorMode(rawValue: raw) else { return }
            new.colorMode = mode
            Task { await model.selectFormat(new) }
        }
        CardOptionRow(
            label: Text("Codec", comment: "Format card row: video compression format, like HEVC or ProRes."),
            options: model.codecs.map { (id: $0, label: Text(verbatim: CodecNames.label($0))) },
            selectedID: selection?.codec ?? model.codecs.first
        ) { id in
            guard var new = selection else { return }
            new.codec = id
            Task { await model.selectFormat(new) }
        }
    }

    @ViewBuilder private var focusRows: some View {
        CardOptionRow(
            label: modeLabel,
            options: modeOptions(lock: model.pro.supportsFocusLock, manual: model.pro.supportsManualFocus),
            selectedID: { switch model.focus { case .auto: "auto"; case .locked: "lock"; case .manual: "manual" } }()
        ) { id in
            Task {
                switch id {
                case "lock": await model.setFocus(.locked)
                case "manual": await model.setFocus(.manual(0.5))
                default: await model.setFocus(.auto)
                }
            }
        }
        if case .manual(let position) = model.focus {
            CardSliderRow(
                label: Text("Distance", comment: "Manual focus slider row: from near to far."),
                value: position, range: 0...1,
                valueText: "\(Int((position * 100).rounded()))"
            ) { new in Task { await model.setFocus(.manual(new)) } }
        }
    }

    @ViewBuilder private var exposureRows: some View {
        CardOptionRow(
            label: modeLabel,
            options: modeOptions(lock: model.pro.supportsExposureLock, manual: model.pro.supportsManualExposure),
            selectedID: { switch model.exposure { case .auto: "auto"; case .locked: "lock"; case .manual: "manual" } }()
        ) { id in
            Task {
                switch id {
                case "lock": await model.setExposure(.locked)
                case "manual":
                    let iso = (model.pro.isoRange.lowerBound + model.pro.isoRange.upperBound) / 2
                    let seconds = ProControlMath.shutterSeconds(at: 0.5, in: model.pro.shutterRange)
                    await model.setExposure(.manual(iso: iso, seconds: seconds))
                default: await model.setExposure(.auto(bias: 0))
                }
            }
        }
        switch model.exposure {
        case .auto(let bias):
            CardSliderRow(
                label: Text("EV", comment: "Exposure slider row label: exposure value (brightness compensation), as on cameras."), value: bias, range: model.pro.biasRange,
                valueText: String(format: "%+.1f", bias)
            ) { new in Task { await model.setExposure(.auto(bias: (new * 10).rounded() / 10)) } }
        case .manual(let iso, let seconds):
            CardSliderRow(
                label: Text("ISO", comment: "Exposure slider row label: sensor sensitivity (ISO), as on cameras."), value: iso, range: model.pro.isoRange,
                valueText: "\(Int(iso))"
            ) { new in Task { await model.setExposure(.manual(iso: new, seconds: seconds)) } }
            CardSliderRow(
                label: Text("Shutter", comment: "Manual exposure slider row: shutter speed."),
                value: ProControlMath.shutterPosition(of: seconds, in: model.pro.shutterRange), range: 0...1,
                valueText: ProControlMath.shutterLabel(seconds)
            ) { position in
                Task { await model.setExposure(.manual(iso: iso, seconds: ProControlMath.shutterSeconds(at: position, in: model.pro.shutterRange))) }
            }
        case .locked:
            EmptyView()
        }
    }

    @ViewBuilder private var whiteBalanceRows: some View {
        CardOptionRow(
            label: modeLabel,
            options: modeOptions(lock: model.pro.supportsWhiteBalanceLock, manual: model.pro.supportsManualWhiteBalance),
            selectedID: { switch model.whiteBalance { case .auto: "auto"; case .locked: "lock"; case .temperature: "manual" } }()
        ) { id in
            Task {
                switch id {
                case "lock": await model.setWhiteBalance(.locked)
                case "manual": await model.setWhiteBalance(.temperature(5500))
                default: await model.setWhiteBalance(.auto)
                }
            }
        }
        if case .temperature(let kelvin) = model.whiteBalance {
            CardSliderRow(
                label: Text("Temperature", comment: "Manual white balance slider row, in kelvin."),
                value: kelvin, range: ProControlMath.kelvinRange,
                valueText: "\(Int(kelvin)) K"
            ) { new in Task { await model.setWhiteBalance(.temperature((new / 50).rounded() * 50)) } }
        }
    }

    /// One setting, so it uses the big-value style, like the Camera app's ASPECT card.
    private var stabilizationPicker: some View {
        CardValuePicker(
            value: model.stabilization.map { stabilizationName($0) } ?? Text(verbatim: "–"),
            options: model.pro.stabilizationModes.map { (id: "\($0.rawValue)", label: stabilizationName($0)) },
            selectedID: model.stabilization.map { "\($0.rawValue)" }
        ) { id in
            guard let raw = Int(id), let option = StabilizationOption(rawValue: raw) else { return }
            Task { await model.setStabilization(option) }
        }
    }

    // MARK: Text

    private var modeLabel: Text {
        Text("Mode", comment: "Row label in a pro control card: automatic, locked or manual.")
    }

    private func modeOptions(lock: Bool, manual: Bool) -> [(id: String, label: Text)] {
        var options: [(id: String, label: Text)] = [(id: "auto", label: Text("Auto", comment: "Pro control option: automatic."))]
        if lock { options.append((id: "lock", label: Text("Lock", comment: "Pro control option: keep the current value fixed."))) }
        if manual { options.append((id: "manual", label: Text("Manual", comment: "Pro control option: set the value by hand."))) }
        return options
    }

    private func title(of item: Tile) -> Text {
        switch item {
        case .format: Text("Format", comment: "Controls panel tile and card title: resolution, frame rate, color and codec.")
        case .focus: Text("Focus", comment: "Controls panel tile: focus mode.")
        case .exposure: Text("Exposure", comment: "Controls panel tile: exposure mode, ISO and shutter.")
        case .whiteBalance: Text("White Balance", comment: "Controls panel tile: white balance mode and temperature.")
        case .stabilization: Text("Stabilization", comment: "Controls panel tile: video stabilization mode.")
        }
    }

    private func stabilizationName(_ option: StabilizationOption) -> Text {
        switch option {
        case .off: Text("Off", comment: "Option that turns a feature off: no countdown, or no stabilization.")
        case .standard: Text("Standard", comment: "Video stabilization mode.")
        case .cinematic: Text("Cinematic", comment: "Video stabilization mode.")
        case .cinematicExtended: Text("Cinematic Extended", comment: "Video stabilization mode.")
        case .previewOptimized: Text("Preview Optimized", comment: "Video stabilization mode.")
        case .cinematicExtendedEnhanced: Text("Cinematic Extended Enhanced", comment: "Video stabilization mode.")
        case .lowLatency: Text("Low Latency", comment: "Video stabilization mode.")
        case .auto: Text("Auto", comment: "Pro control option: automatic.")
        }
    }
}

