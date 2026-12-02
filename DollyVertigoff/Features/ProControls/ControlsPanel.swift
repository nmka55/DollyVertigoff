import SwiftUI

/// The controls panel behind the six-squares button (D-042, D-052), styled like the iOS 27
/// Camera app the owner showed (D-086): a black card with round tiles and uppercase labels.
/// Tapping a tile opens its card (no ×: tap outside or swipe down, D-094) with labelled rows; the selected option is
/// tinted with a dot. Only what the device offers is listed (D-015, D-034, D-079).
struct ControlsPanel: View {
    let model: CameraModel
    let rotation: Double
    @State private var tile: Tile?

    enum Tile: CaseIterable, Identifiable {
        case format, focus, exposure, whiteBalance, stabilization
        var id: Self { self }
    }

    var body: some View {
        Group {
            if let tile {
                CameraCard(title: title(of: tile)) {  // no × (owner, D-094); tap outside or swipe down
                    detail(for: tile)
                }
            } else {
                CameraCard(title: nil) {
                    Capsule().fill(.white.opacity(0.35)).frame(width: 36, height: 5)  // like the panel's grabber
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 18) {
                        ForEach(Tile.allCases) { item in
                            tileView(item)
                        }
                    }
                    .padding(.bottom, 4)
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: tile)
    }

    // MARK: Tiles

    private func tileView(_ item: Tile) -> CircleTile {
        switch item {
        case .format:
            let text = model.formatSelection.map { "\(Resolution(width: $0.width, height: $0.height).label)\n\($0.frameRate)" } ?? "–"
            return CircleTile(caption: title(of: item), text: text, rotation: rotation) { tile = item }
        case .focus:
            return CircleTile(caption: title(of: item), systemImage: "scope", isActive: model.focus != .auto, rotation: rotation) { tile = item }
        case .exposure:
            return CircleTile(caption: title(of: item), systemImage: "plusminus.circle", isActive: model.exposure != .auto(bias: 0), rotation: rotation) { tile = item }
        case .whiteBalance:
            return CircleTile(caption: title(of: item), systemImage: "thermometer.medium", isActive: model.whiteBalance != .auto, rotation: rotation) { tile = item }
        case .stabilization:
            let isOn = model.stabilization.map { $0 != .off } ?? false
            return CircleTile(caption: title(of: item), systemImage: "gyroscope", isActive: isOn, rotation: rotation) { tile = item }
        }
    }

    // MARK: Cards

    private func detail(for item: Tile) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            switch item {
            case .format: formatRows
            case .focus: focusRows
            case .exposure: exposureRows
            case .whiteBalance: whiteBalanceRows
            case .stabilization: stabilizationRow
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Resolution, frame rate, color and codec together, like the Camera app's FORMAT card.
    @ViewBuilder private var formatRows: some View {
        let selection = model.formatSelection
        let sizes = FormatCatalog.resolutions(in: model.formats)
        OptionTextRow(
            label: Text("Resolution", comment: "Format card row: video resolution."),
            options: sizes.map { (id: "\($0.width)x\($0.height)", label: Text(verbatim: $0.label)) },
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
        OptionTextRow(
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
        OptionTextRow(
            label: Text("Color", comment: "Format card row: SDR, HDR or Log color."),
            options: modes.map { (id: "\($0.rawValue)", label: Text(verbatim: $0.label)) },
            selectedID: selection.map { "\($0.colorMode.rawValue)" }
        ) { id in
            guard var new = selection, let raw = Int(id), let mode = ColorMode(rawValue: raw) else { return }
            new.colorMode = mode
            Task { await model.selectFormat(new) }
        }
        OptionTextRow(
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
        OptionTextRow(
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
            LabeledSlider(
                value: position, range: 0...1,
                minimumLabel: Text("Near", comment: "Manual focus slider end: nearest focus."),
                maximumLabel: Text("Far", comment: "Manual focus slider end: farthest focus."),
                valueText: "\(Int((position * 100).rounded()))"
            ) { new in Task { await model.setFocus(.manual(new)) } }
        }
    }

    @ViewBuilder private var exposureRows: some View {
        OptionTextRow(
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
            LabeledSlider(
                value: bias, range: model.pro.biasRange,
                minimumLabel: Text(verbatim: "−"), maximumLabel: Text(verbatim: "+"),
                valueText: String(format: "%+.1f EV", bias)
            ) { new in Task { await model.setExposure(.auto(bias: (new * 10).rounded() / 10)) } }
        case .manual(let iso, let seconds):
            LabeledSlider(
                value: iso, range: model.pro.isoRange,
                minimumLabel: Text(verbatim: "ISO"), maximumLabel: Text(verbatim: ""),
                valueText: "\(Int(iso))"
            ) { new in Task { await model.setExposure(.manual(iso: new, seconds: seconds)) } }
            LabeledSlider(
                value: ProControlMath.shutterPosition(of: seconds, in: model.pro.shutterRange), range: 0...1,
                minimumLabel: Image(systemName: "hare"), maximumLabel: Image(systemName: "tortoise"),
                valueText: ProControlMath.shutterLabel(seconds)
            ) { position in
                Task { await model.setExposure(.manual(iso: iso, seconds: ProControlMath.shutterSeconds(at: position, in: model.pro.shutterRange))) }
            }
        case .locked:
            EmptyView()
        }
    }

    @ViewBuilder private var whiteBalanceRows: some View {
        OptionTextRow(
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
            LabeledSlider(
                value: kelvin, range: ProControlMath.kelvinRange,
                minimumLabel: Image(systemName: "lightbulb"), maximumLabel: Image(systemName: "cloud.sun"),
                valueText: "\(Int(kelvin)) K"
            ) { new in Task { await model.setWhiteBalance(.temperature((new / 50).rounded() * 50)) } }
        }
    }

    private var stabilizationRow: some View {
        OptionTextRow(
            label: modeLabel,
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

/// A native Slider with end labels and the current value.
private struct LabeledSlider<MinLabel: View, MaxLabel: View>: View {
    let value: Double
    let range: ClosedRange<Double>
    let minimumLabel: MinLabel
    let maximumLabel: MaxLabel
    let valueText: String
    let onChange: (Double) -> Void

    var body: some View {
        HStack(spacing: 8) {
            // Slider's own end-label slots need one shared type; these mix Text and Image.
            minimumLabel.font(.caption)
            Slider(
                value: Binding(get: { value }, set: { onChange($0) }),
                in: range.lowerBound < range.upperBound ? range : range.lowerBound...(range.lowerBound + 1)
            ) {
                Text(verbatim: valueText)
            }
            .tint(CameraStyle.accent)
            maximumLabel.font(.caption)
            Text(verbatim: valueText)
                .font(.caption.monospacedDigit())
                .frame(minWidth: 64, alignment: .trailing)
        }
        .foregroundStyle(.white)
    }
}
