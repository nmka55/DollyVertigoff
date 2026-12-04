import SwiftUI

/// The controls panel behind the six-dots button, like the Camera app's (D-042, D-096): round
/// tiles, each opening a card with a ‹ button. FORMAT opened from the top bar shows × instead.
/// Only what the device offers is listed (D-015, D-079).
struct ControlsPanel: View {
    let model: CameraModel
    let rotation: Double
    /// Set when the panel is opened straight onto one card (FORMAT from the top bar).
    var startTile: Tile?
    /// The open card, kept by the camera screen and cleared when the panel opens, so the panel
    /// always starts at its tiles (D-152).
    @Binding var tile: Tile?
    let close: () -> Void
    @Environment(AppSettings.self) private var settings

    enum Tile: CaseIterable, Identifiable {
        case format, focus, exposure, whiteBalance, stabilization, lensSwitching, guide
        var id: Self { self }
    }

    /// LENS SWITCHING only on phones with more than one back lens (D-129).
    private var tiles: [Tile] {
        Tile.allCases.filter { $0 != .lensSwitching || model.showsLensChoice }
    }

    init(model: CameraModel, rotation: Double, startTile: Tile? = nil, tile: Binding<Tile?> = .constant(nil), close: @escaping () -> Void) {
        self.model = model
        self.rotation = rotation
        self.startTile = startTile
        self._tile = tile
        self.close = close
    }

    private var shownTile: Tile? { startTile ?? tile }

    var body: some View {
        Group {
            if let tile = shownTile {
                CameraCard(
                    title: title(of: tile),
                    leading: startTile == nil ? .back({ self.tile = nil }) : .close(close)
                ) {
                    detail(for: tile)
                }
            } else {
                CameraCard(title: nil, showsGrabber: true) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 3), spacing: 22) {
                        ForEach(tiles) { item in
                            tileView(item)
                        }
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: shownTile)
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
        case .lensSwitching:
            return CircleTile(caption: title(of: item), systemImage: "arrow.triangle.2.circlepath.camera", isActive: model.lensSwitchingChanged, rotation: rotation) { tile = item }
        case .guide:
            let shown = settings.frameGuidance.effective(stabilized: model.isStabilized)
            return CircleTile(caption: title(of: item), systemImage: "squareshape.split.3x3", isActive: shown != .standard, rotation: rotation) { tile = item }
        }
    }

    // MARK: Cards

    private func detail(for item: Tile) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            switch item {
            case .format: formatRows
            case .focus: focusRows
            case .exposure: exposureRows
            case .whiteBalance: whiteBalanceRows
            case .stabilization: stabilizationPicker
            case .lensSwitching: lensSwitchingPicker
            case .guide: guidePicker
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// RESOLUTION, FRAME RATE, COLOR, CODEC in aligned columns, like the Camera app's FORMAT.
    /// The first row's centre sits 83.5 pt below the card's top (measured).
    private static let firstRowTop = CameraStyle.Card.firstRowCentre - CardOptionRow.lineHeight / 2 - 37

    @ViewBuilder private var formatRows: some View {
        let selection = model.formatSelection
        Color.clear.frame(height: Self.firstRowTop)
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

    // Focus, Exposure and White Balance, without labels (D-149): the mode as the big value,
    // the modes as options, and a slider with its reading when the mode needs one.

    private var focusModeID: String {
        switch model.focus { case .auto: "auto"; case .locked: "lock"; case .manual: "manual" }
    }

    @ViewBuilder private var focusRows: some View {
        let modes = modeOptions(lock: model.pro.supportsFocusLock, manual: model.pro.supportsManualFocus)
        CardValuePicker(value: modeName(focusModeID, in: modes), options: modes, selectedID: focusModeID) { id in
            Task {
                switch id {
                case "lock": await model.setFocus(.locked)
                case "manual": await model.setFocus(.manual(0.5))
                default: await model.setFocus(.auto)
                }
            }
        } below: {
            if case .manual(let position) = model.focus {
                CardBareSlider(
                    label: Text("Distance", comment: "Manual focus slider row: from near to far."),
                    value: position, range: 0...1,
                    readout: "\(Int((position * 100).rounded()))"
                ) { new in Task { await model.setFocus(.manual(new)) } }
                .padding(.top, 8)
            }
        }
    }

    private var exposureModeID: String {
        switch model.exposure { case .auto: "auto"; case .locked: "lock"; case .manual: "manual" }
    }

    private func setExposureMode(_ id: String) {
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

    @ViewBuilder private var exposureRows: some View {
        let modes = modeOptions(lock: model.pro.supportsExposureLock, manual: model.pro.supportsManualExposure)
        switch model.exposure {
        case .auto(let bias):
            // The Camera app's EXPOSURE card (D-148): the EV value over the ruler; the modes under it.
            VStack(spacing: 0) {
                CardBigValue(text: Text(verbatim: ExposureRuler.text(bias)))
                // Measured: the centre tick's top 102.3 pt below the card's top.
                ExposureRuler(value: bias, range: model.pro.biasRange) { new in
                    Task { await model.setExposure(.auto(bias: new)) }
                }
                .padding(.top, 102.3 - (CameraStyle.Card.valueCentre + CardBigValue.height / 2))
                CardOptionsLayout(lineHeight: 30) {
                    ForEach(modes, id: \.id) { option in
                        CardOption(label: option.label, isSelected: option.id == exposureModeID, showsDot: false) { setExposureMode(option.id) }
                    }
                }
                .padding(.top, 14)
            }
            .frame(maxWidth: .infinity)
            .cardContentInsets()
        case .locked:
            CardValuePicker(value: modeName("lock", in: modes), options: modes, selectedID: "lock") { setExposureMode($0) }
        case .manual(let iso, let seconds):
            CardValuePicker(value: modeName("manual", in: modes), options: modes, selectedID: "manual") { setExposureMode($0) } below: {
                VStack(spacing: 0) {
                    CardBareSlider(
                        label: Text("ISO", comment: "Exposure slider row label: sensor sensitivity (ISO), as on cameras."),
                        value: iso, range: model.pro.isoRange, readout: "ISO \(Int(iso))"
                    ) { new in Task { await model.setExposure(.manual(iso: new, seconds: seconds)) } }
                    CardBareSlider(
                        label: Text("Shutter", comment: "Manual exposure slider row: shutter speed."),
                        value: ProControlMath.shutterPosition(of: seconds, in: model.pro.shutterRange), range: 0...1,
                        readout: ProControlMath.shutterLabel(seconds)
                    ) { position in
                        Task { await model.setExposure(.manual(iso: iso, seconds: ProControlMath.shutterSeconds(at: position, in: model.pro.shutterRange))) }
                    }
                }
                .padding(.top, 8)
            }
        }
    }

    private var whiteBalanceModeID: String {
        switch model.whiteBalance { case .auto: "auto"; case .locked: "lock"; case .temperature: "manual" }
    }

    @ViewBuilder private var whiteBalanceRows: some View {
        let modes = modeOptions(lock: model.pro.supportsWhiteBalanceLock, manual: model.pro.supportsManualWhiteBalance)
        CardValuePicker(value: modeName(whiteBalanceModeID, in: modes), options: modes, selectedID: whiteBalanceModeID) { id in
            Task {
                switch id {
                case "lock": await model.setWhiteBalance(.locked)
                case "manual": await model.setWhiteBalance(.temperature(5500))
                default: await model.setWhiteBalance(.auto)
                }
            }
        } below: {
            if case .temperature(let kelvin) = model.whiteBalance {
                CardBareSlider(
                    label: Text("Temperature", comment: "Manual white balance slider row, in kelvin."),
                    value: kelvin, range: ProControlMath.kelvinRange, readout: "\(Int(kelvin)) K"
                ) { new in Task { await model.setWhiteBalance(.temperature((new / 50).rounded() * 50)) } }
                .padding(.top, 8)
            }
        }
    }

    /// The name of a mode among the offered ones ("Auto", "Lock", "Manual").
    private func modeName(_ id: String, in modes: [(id: String, label: Text)]) -> Text {
        modes.first { $0.id == id }?.label ?? Text(verbatim: "–")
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

    /// Auto or One Lens. With a lens chosen in the top bar, switching is off and the card
    /// says why (D-129).
    private var lensSwitchingPicker: some View {
        let lensChosen = model.lensChoice != .auto
        let footnote: Text = if lensChosen {
            Text("Off while a lens is chosen in the top bar. Set the lens to Auto to use this.", comment: "Footnote on the Lens Switching card while one lens is chosen in the top bar.")
        } else if settings.lensSwitching == .auto {
            Text("The camera switches to the best lens as it zooms. A switch during a take can show as a small jump.", comment: "Footnote on the Lens Switching card for Auto.")
        } else {
            Text("The whole take stays on the lens that covers both zooms. Zoom past that lens is digital.", comment: "Footnote on the Lens Switching card for One Lens.")
        }
        return CardValuePicker(
            value: lensChosen ? Text("Off", comment: "Option that turns a feature off, like no stabilization or no automatic lens switching.") : lensSwitchingName(settings.lensSwitching),
            options: LensSwitching.allCases.map { (id: $0.rawValue, label: lensSwitchingName($0)) },
            selectedID: lensChosen ? nil : settings.lensSwitching.rawValue,
            footnote: footnote,
            isDisabled: lensChosen
        ) { id in
            if let option = LensSwitching(rawValue: id) { settings.lensSwitching = option }
        }
    }

    private func lensSwitchingName(_ option: LensSwitching) -> Text {
        switch option {
        case .auto: Text("Auto", comment: "Pro control option: automatic.")
        case .oneLens: Text("One Lens", comment: "Lens Switching option: the whole take stays on one lens.")
        }
    }

    /// GUIDE (D-145): Rule of Thirds, Golden Ratio, Off; Outline and Transparent Frame only
    /// with stabilization Off, the only case where their frame matches the screen.
    private var guidePicker: some View {
        let stabilized = model.isStabilized
        let shown = settings.frameGuidance.effective(stabilized: stabilized)
        return CardValuePicker(
            value: guideName(shown),
            options: FrameGuidance.available(stabilized: stabilized).map { (id: $0.rawValue, label: guideName($0)) },
            selectedID: shown.rawValue,
            footnote: stabilized
                ? Text("Outline and Transparent Frame appear when Stabilization is Off.", comment: "Footnote on the Guide card while the video is stabilized.")
                : Text("Outline and Transparent Frame show the take's first frame while recording.", comment: "Footnote on the Guide card while stabilization is off.")
        ) { id in
            if let option = FrameGuidance(rawValue: id) { settings.frameGuidance = option }
        }
    }

    private func guideName(_ option: FrameGuidance) -> Text {
        switch option {
        case .thirds: Text("Rule of Thirds", comment: "Guide option: grid lines at thirds of the picture.")
        case .goldenRatio: Text("Golden Ratio", comment: "Guide option: grid lines at the golden ratio of the picture.")
        case .outline: Text("Outline", comment: "Guide option: edge lines traced from the take's first frame, shown while recording.")
        case .transparent: Text("Transparent Frame", comment: "Guide option: the take's first frame, see-through, shown while recording.")
        case .none: Text("Off", comment: "Option that turns a feature off, like no stabilization or no automatic lens switching.")
        }
    }

    // MARK: Text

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
        case .lensSwitching: Text("Lens Switching", comment: "Controls panel tile: whether the camera may switch lenses during a take.")
        case .guide: Text("Guide", comment: "Controls panel tile and card title: grid or first-frame guide over the camera picture.")
        }
    }

    private func stabilizationName(_ option: StabilizationOption) -> Text {
        switch option {
        case .off: Text("Off", comment: "Option that turns a feature off, like no stabilization or no automatic lens switching.")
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

