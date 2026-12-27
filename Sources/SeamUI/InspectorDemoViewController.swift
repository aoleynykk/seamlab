#if canImport(UIKit)
import UIKit
import SwiftUI
import SeamCore

/// Edits the calibration panorama or a single image chosen in the system picker.
@MainActor
public final class InspectorDemoViewController: UIViewController {
    private let overview = SeamOverviewView(frame: .zero)
    private let slides = SlidePairView(frame: .zero)
    private let inspectButton = UIButton(configuration: .tinted())
    private let metadata = UILabel()
    private let hint = UIStackView()
    private let tip = UILabel()
    private let faceScan = FaceScan()
    private let faceButton = UIButton(configuration: .tinted())
    private var seamButtons: [UIButton] = []
    private let detail = PhotoPreview(frame: .zero)
    private let status = UILabel()
    private let protectionBar = UIStackView()
    private let advice = UILabel()
    private let primary = UIButton(configuration: .tinted())
    private let secondary = UIButton(configuration: .plain())
    private let tools = EditorToolbar(frame: .zero)
    private let openButton = UIButton(type: .system)
    private let exportButton = UIButton(configuration: .filled())
    private var exporting: Task<Void, Never>?
    private var seam = 0
    private var damaged = false
    private var framing: PhotoFraming?
    private weak var undoButton: UIButton?
    private var source: EditorSource?
    private weak var stripeButton: UIButton?
    private let sampleButton = UIButton(configuration: .plain())
    private let caption = UILabel()
    private var loading: Task<Void, Never>?

    public override func viewDidLoad() {
        super.viewDidLoad()
        overrideUserInterfaceStyle = .dark
        view.backgroundColor = UIColor(red: 0.062, green: 0.067, blue: 0.078, alpha: 1)
        view.tintColor = UIColor(red: 0.86, green: 0.95, blue: 0.47, alpha: 1)
        let scroll = UIScrollView()
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.panGestureRecognizer.require(toFail: overview.pan)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        let dock = UIView()
        for item in [scroll, dock] as [UIView] { view.addSubview(item) }
        scroll.addSubview(stack)
        dock.addSubview(tools)
        dock.addSubview(openButton)
        for item in [scroll, stack, dock, tools, openButton] as [UIView] {
            item.translatesAutoresizingMaskIntoConstraints = false
        }

        let header = makeHeader()
        caption.font = .preferredFont(forTextStyle: .footnote)
        caption.textAlignment = .right
        caption.adjustsFontForContentSizeCategory = true
        caption.numberOfLines = 0
        caption.accessibilityIdentifier = "photo.info"
        caption.textColor = .secondaryLabel
        let picker = UIHostingController(rootView: PhotoPickerButton { [weak self] item in
            self?.loadSource { .imported(try await PhotoPickerButton.load(item)) }
        })
        addChild(picker)
        picker.sizingOptions = .intrinsicContentSize
        picker.view.backgroundColor = .clear
        picker.view.setContentCompressionResistancePriority(.required, for: .horizontal)
        sampleButton.configuration?.title = "Sample"
        sampleButton.configuration?.buttonSize = .small
        sampleButton.configuration?.baseForegroundColor = .secondaryLabel
        sampleButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        sampleButton.accessibilityIdentifier = "photo.sample"
        sampleButton.isHidden = true
        sampleButton.addAction(UIAction { [weak self] _ in
            self?.loadSource(EditorSource.loadCalibration)
        }, for: .touchUpInside)
        configureFaceButton()
        let summary = UIStackView(arrangedSubviews: [picker.view, UIView(), caption, faceButton, sampleButton])
        summary.alignment = .center
        summary.spacing = 8
        let inspection = makeInspectionHeader()
        overview.onSelect = { [weak self] index in self?.select(index) }
        overview.onMark = { [weak self] point in
            self?.framing?.toggleMark(at: point)
            self?.render()
        }
        overview.onGesture = { [weak self] gesture in
            self?.framing?.handle(gesture)
            self?.render()
        }
        configureProtectionBar()
        let divider = UIView()
        divider.backgroundColor = .separator
        hint.spacing = 8
        hint.alignment = .center
        tip.accessibilityIdentifier = "editor.hint"
        tip.numberOfLines = 0
        tip.font = .preferredFont(forTextStyle: .footnote)
        tip.adjustsFontForContentSizeCategory = true
        tip.textColor = .secondaryLabel
        let hand = UIImageView(image: UIImage(systemName: "hand.tap"))
        hand.tintColor = .secondaryLabel
        hint.addArrangedSubview(hand)
        hint.addArrangedSubview(tip)
        for item in [header, summary, overview, hint, protectionBar, divider, inspection, slides, detail] as [UIView] {
            stack.addArrangedSubview(item)
        }
        picker.didMove(toParent: self)
        stack.setCustomSpacing(8, after: summary)
        stack.setCustomSpacing(6, after: overview)
        let magnifierHeight = detail.heightAnchor.constraint(equalTo: detail.widthAnchor, multiplier: 0.5)
        magnifierHeight.priority = .defaultHigh
        let minimumHintHeight = hint.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        minimumHintHeight.priority = .defaultHigh
        let safe = view.safeAreaLayoutGuide
        let content = scroll.contentLayoutGuide
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: safe.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: dock.topAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -18),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -18),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -36),
            overview.heightAnchor.constraint(equalTo: overview.widthAnchor, multiplier: 1350.0 / 3240.0),
            magnifierHeight,
            divider.heightAnchor.constraint(equalToConstant: 1 / traitCollection.displayScale),
            minimumHintHeight,
            dock.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 10),
            dock.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -10),
            dock.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8),
            tools.leadingAnchor.constraint(equalTo: dock.leadingAnchor),
            tools.trailingAnchor.constraint(equalTo: dock.trailingAnchor),
            tools.topAnchor.constraint(equalTo: dock.topAnchor),
            tools.bottomAnchor.constraint(equalTo: dock.bottomAnchor),
            openButton.centerXAnchor.constraint(equalTo: dock.centerXAnchor),
            openButton.centerYAnchor.constraint(equalTo: dock.centerYAnchor),
            openButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
        configureTools()
        loadSource(EditorSource.loadCalibration)
    }

    private func makeHeader() -> UIStackView {
        let heading = label("SeamLab", .title2)
        heading.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .systemFont(ofSize: 24, weight: .bold))
        heading.accessibilityTraits.insert(.header)
        let logo = UIImageView(image: UIImage(systemName: "rectangle.split.3x1.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .bold)))
        let header = UIStackView(arrangedSubviews: [logo, heading, UIView(), exportButton])
        header.alignment = .center
        header.spacing = 8
        exportButton.configuration?.cornerStyle = .capsule
        exportButton.configuration?.baseForegroundColor = .black
        exportButton.configuration?.imagePadding = 6
        exportButton.configuration?.preferredSymbolConfigurationForImage = .init(textStyle: .subheadline)
        exportButton.configuration?.contentInsets = .init(top: 10, leading: 18, bottom: 10, trailing: 18)
        exportButton.accessibilityIdentifier = "export.png"
        exportButton.isEnabled = false
        exportButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        exportButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        exportButton.addAction(UIAction { [weak self] _ in self?.toggleExport() }, for: .touchUpInside)
        return header
    }

    private func configureTools() {
        updateDockHeight()
        tools.onClose = { [weak self] in self?.showTools(false) }
        seamButtons = [
            tools.addTool("Seam 1", id: "seam.first", symbol: "rectangle.lefthalf.filled") { [weak self] in self?.select(0) },
            tools.addTool("Seam 2", id: "seam.second", symbol: "rectangle.righthalf.filled") { [weak self] in self?.select(1) }
        ]
        undoButton = tools.addTool("Undo crop", id: "photo.undo", symbol: "arrow.uturn.backward") { [weak self] in
            self?.exporting?.cancel()
            self?.framing?.undo()
            self?.render()
        }
        undoButton?.isEnabled = false
        tools.addTool("Reset", id: "seam.reset", symbol: "arrow.counterclockwise") { [weak self] in
            self?.framing?.reset()
            self?.setFault(false)
        }
        stripeButton = tools.addTool("Add 1 px stripe", id: "seam.fault", symbol: "testtube.2") { [weak self] in
            self?.setInspecting(true)
            self?.setFault(true)
        }
        openButton.setTitle("Open tools", for: .normal)
        openButton.accessibilityIdentifier = "editor.open"
        openButton.isHidden = true
        openButton.addAction(UIAction { [weak self] _ in self?.showTools(true) }, for: .touchUpInside)
    }

    /// Keep the current crop and marks until the replacement has fully decoded.
    func loadSource(_ read: @escaping () async throws -> EditorSource) {
        loading?.cancel()
        exporting?.cancel()
        loading = Task { [weak self] in
            do {
                let next = try await read()
                try Task.checkCancellation()
                guard let fill = PhotoTransform(filling: next.size) else { throw ImportedPhoto.Failure.unreadableImage }
                guard let self else { return }
                self.source = next
                self.framing = PhotoFraming(fill: fill)
                self.damaged = false
                self.seam = 0
                self.setInspecting(false)
                self.loading = nil
                self.faceScan.cancel()
                self.updateActions()
                self.render()
            } catch {
                guard let self, !Task.isCancelled else { return }
                self.loading = nil
                self.updateActions()
                if self.source == nil { self.status.text = "Choose a photo to start." }
                let alert = UIAlertController(title: "Could not load photo",
                    message: "Check that the image is available and try another photo.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                self.present(alert, animated: true)
            }
        }
        updateActions()
    }

    private func updateActions() {
        let importing = loading != nil
        inspectButton.isEnabled = source != nil
        caption.text = importing ? "Loading photo…" : "3 slides  ·  4:5"
        sampleButton.isHidden = importing || source?.isCalibration != false
        caption.isHidden = !sampleButton.isHidden
        stripeButton?.isHidden = source?.isCalibration == false
        let canCancel = exporting != nil || (importing && source != nil)
        exportButton.configuration?.image = UIImage(systemName: canCancel ? "xmark" : "square.and.arrow.up")
        exportButton.configuration?.title = canCancel ? "Cancel" : "Export"
        exportButton.isEnabled = canCancel || (!importing && framing?.exportPhoto != nil)
    }

    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        exporting?.cancel()
    }

    private func toggleExport() {
        if let loading {
            loading.cancel()
            self.loading = nil
            updateActions()
            return
        }
        if let exporting {
            exporting.cancel()
            return
        }
        guard let source, let photo = framing?.exportPhoto else { return }
        let striped = damaged
        exporting = Task { [weak self] in
            defer {
                self?.exporting = nil
                self?.updateActions()
            }
            do {
                let files = try await source.writeVerified(photo: photo, striped: striped)
                try Task.checkCancellation()
                self?.showVerifiedFiles(files)
            } catch {
                guard !Task.isCancelled else { return }
                let message: String
                if case CarouselPNGExport.Failure.mismatch(let diff) = error {
                    let columns = diff.columns.sorted().prefix(6).map(String.init).joined(separator: ", ")
                    message = "\(diff.pixels) pixels differ in \(diff.columns.count) columns (x = \(columns))."
                } else {
                    message = "Could not write or verify all three PNGs. Check available storage and try again."
                }
                let alert = UIAlertController(title: "Export failed", message: message, preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                self?.present(alert, animated: true)
            }
        }
        updateActions()
    }

    private func showVerifiedFiles(_ files: CarouselPNGExport.Files) {
        let alert = UIAlertController(title: "3 PNGs verified",
            message: "1080 × 1350 px each. All 4,374,000 pixels match the full crop, including both cuts.",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Discard", style: .cancel))
        alert.addAction(UIAlertAction(title: "Share", style: .default) { [weak self] _ in
            guard let self else { return }
            let sheet = UIActivityViewController(activityItems: files.urls, applicationActivities: nil)
            sheet.popoverPresentationController?.sourceView = exportButton
            sheet.popoverPresentationController?.sourceRect = exportButton.bounds
            sheet.completionWithItemsHandler = { [files] _, _, _, _ in
                withExtendedLifetime(files) {}
            }
            present(sheet, animated: true)
        })
        present(alert, animated: true)
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        framing?.handle(.cancel)
        render()
        super.viewWillTransition(to: size, with: coordinator)
    }

    private var dockHeight: NSLayoutConstraint?

    private func updateDockHeight() {
        let font = UIFont.preferredFont(forTextStyle: .caption1, compatibleWith: traitCollection)
        let height = max(78, ceil(font.lineHeight) + 58)
        if dockHeight == nil {
            dockHeight = tools.heightAnchor.constraint(equalToConstant: height)
            dockHeight?.isActive = true
        }
        dockHeight?.constant = height
    }

    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if isViewLoaded, previousTraitCollection?.preferredContentSizeCategory != traitCollection.preferredContentSizeCategory {
            updateDockHeight()
        }
    }

    private func label(_ text: String, _ style: UIFont.TextStyle) -> UILabel {
        let result = UILabel()
        result.text = text
        result.font = .preferredFont(forTextStyle: style)
        result.adjustsFontForContentSizeCategory = true
        result.numberOfLines = 0
        return result
    }

    private func showTools(_ visible: Bool) {
        tools.isHidden = !visible
        openButton.isHidden = visible
        let focus: UIView = visible ? tools.closeButton : openButton
        UIAccessibility.post(notification: .layoutChanged, argument: focus)
    }

    private func select(_ index: Int) {
        seam = index
        render()
    }

    private func setFault(_ enabled: Bool) {
        exporting?.cancel()
        damaged = enabled
        render()
    }

    private func makeInspectionHeader() -> UIStackView {
        status.numberOfLines = 0
        status.font = .preferredFont(forTextStyle: .headline)
        status.adjustsFontForContentSizeCategory = true
        status.text = "Loading calibration images…"
        status.accessibilityIdentifier = "inspector.status"
        detail.isAccessibilityElement = true
        detail.accessibilityIdentifier = "inspector.detail"
        metadata.font = .preferredFont(forTextStyle: .footnote)
        metadata.adjustsFontForContentSizeCategory = true
        metadata.numberOfLines = 0
        metadata.textColor = .secondaryLabel
        inspectButton.accessibilityIdentifier = "inspector.toggle"
        inspectButton.configuration?.cornerStyle = .capsule
        inspectButton.configuration?.imagePadding = 6
        inspectButton.setContentHuggingPriority(.required, for: .horizontal)
        inspectButton.configuration?.preferredSymbolConfigurationForImage = .init(textStyle: .subheadline)
        inspectButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        inspectButton.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            setInspecting(detail.isHidden)
            render()
        }, for: .touchUpInside)
        setInspecting(false)
        let title = UIStackView(arrangedSubviews: [status, metadata])
        title.axis = .vertical
        title.spacing = 3
        let inspection = UIStackView(arrangedSubviews: [title, inspectButton])
        inspection.alignment = .center
        inspection.spacing = 8
        return inspection
    }

    private func setInspecting(_ inspecting: Bool) {
        metadata.isAccessibilityElement = !inspecting
        slides.isHidden = inspecting
        detail.isHidden = !inspecting
        inspectButton.configuration?.title = inspecting ? "Slides" : "Inspect"
        inspectButton.configuration?.image = UIImage(systemName: inspecting ? "rectangle.split.2x1" : "plus.magnifyingglass")
    }

    private func configureFaceButton() {
        faceButton.isHidden = true
        faceButton.accessibilityIdentifier = "faces.toggle"
        faceButton.configuration?.image = UIImage(systemName: "person.crop.square")
        faceButton.configuration?.buttonSize = .small
        faceButton.configuration?.imagePadding = 4
        faceButton.configuration?.cornerStyle = .capsule
        faceButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        faceButton.addAction(UIAction { [weak self] _ in
            self?.framing?.toggleFaceProtection()
            self?.render()
        }, for: .touchUpInside)
    }

    private func updateFaces(in source: EditorSource, framing: PhotoFraming) {
        if case .imported(let input) = source {
            faceScan.scan(input, at: framing.faceScanTransform) { [weak self] regions in
                self?.framing?.installFaces(regions)
                self?.render()
            }
        }
        if !framing.hasRegions {
            let message: String
            switch faceScan.status {
            case .checking:
                message = "Checking faces at both cuts…"
            case .incomplete where framing.protectsFaces:
                message = "Face check incomplete. Hold to protect a detail."
            case .complete where framing.protectsFaces:
                message = "No faces found. Hold to protect a detail."
            default:
                message = "Pinch to zoom, then drag. Hold to protect a detail."
            }
            if tip.text != message { tip.text = message }
        }
        let count = framing.detectedFaces.count
        faceButton.isHidden = count == 0
        guard count > 0 else { return }
        let title = count == 1 ? "1 face" : "\(count) faces"
        let text = framing.protectsFaces ? title : "Faces off"
        if faceButton.configuration?.title != text {
            faceButton.configuration?.title = text
            faceButton.configuration?.baseForegroundColor = framing.protectsFaces ? view.tintColor : .secondaryLabel
            faceButton.accessibilityLabel = "Protect \(title)"
            faceButton.accessibilityValue = framing.protectsFaces ? "On" : "Off"
        }
        faceButton.isEnabled = framing.exportPhoto != nil
    }

    private func configureProtectionBar() {
        protectionBar.isHidden = true
        protectionBar.spacing = 4
        protectionBar.alignment = .center
        advice.accessibilityIdentifier = "protection.status"
        advice.font = .preferredFont(forTextStyle: .subheadline)
        advice.adjustsFontForContentSizeCategory = true
        advice.numberOfLines = 0
        protectionBar.addArrangedSubview(advice)
        for button in [primary, secondary] {
            button.setContentHuggingPriority(.required, for: .horizontal)
            button.setContentCompressionResistancePriority(.required, for: .horizontal)
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
            protectionBar.addArrangedSubview(button)
        }
        primary.addAction(UIAction { [weak self] _ in
            guard let self, let framing else { return }
            if framing.preview != nil {
                self.framing?.applyShift()
            } else if framing.protection == .clear {
                exporting?.cancel()
                self.framing?.undo()
            } else {
                self.framing?.previewShift()
            }
            render()
        }, for: .touchUpInside)
        secondary.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            if case .shift = framing?.protection {
                framing?.ignoreShift()
            } else {
                framing?.clearMarks()
            }
            render()
        }, for: .touchUpInside)
    }

    private func updateProtectionBar(_ framing: PhotoFraming) {
        hint.isHidden = framing.hasRegions
        protectionBar.isHidden = !framing.hasRegions
        guard framing.hasRegions else { return }
        if faceScan.status == .checking {
            advice.text = "Checking faces at both cuts…"
            primary.isHidden = true
            secondary.isHidden = true
            return
        }
        let action: String?
        var alternative = framing.marks.isEmpty ? nil : "Clear"
        switch framing.protection {
        case let .shift(dx):
            let direction = dx < 0 ? "left" : "right"
            advice.text = "\(framing.preview == nil ? "Shift" : "Preview") \(abs(dx)) px \(direction)"
            action = framing.preview == nil ? "Preview" : "Apply"
            alternative = "Ignore"
        case .clear:
            advice.text = framing.protectsFaces && faceScan.status == .incomplete
                ? "Face check incomplete. Check both cuts." : "Both cuts clear"
            action = framing.canUndo ? "Undo" : nil
        case .blocked:
            advice.text = "No safe shift. Try zooming in."
            action = nil
        case .cropped:
            advice.text = framing.faces.isEmpty ? "A mark is cropped. Reframe first."
                : "A protected area is cropped. Reframe first."
            action = nil
        case nil:
            advice.text = framing.ignored ? "Split kept" : "Reframing…"
            action = nil
        }
        primary.isHidden = action == nil
        primary.configuration?.title = action
        secondary.isHidden = alternative == nil
        secondary.configuration?.title = alternative
    }

    private func render() {
        guard let source, let framing else { return }
        let image = source.preview(striped: damaged)
        let cut = Carousel.seams[seam]
        let area = CGRect(x: cut - 48, y: 716, width: 96, height: 48)
        let photo = framing.preview ?? framing.photo
        if framing.exportPhoto == nil { exporting?.cancel() }
        if loading == nil && exporting == nil {
            exportButton.isEnabled = framing.exportPhoto != nil
        }
        overview.display(image, photo: photo, selectedIndex: seam, marks: framing.marks, faces: framing.faces)
        if !slides.isHidden { slides.display(image, photo: photo, seam: seam) }
        detail.display(image, photo: photo, documentRect: area)
        for (index, button) in seamButtons.enumerated() where button.isSelected != (seam == index) {
            button.isSelected = seam == index
        }
        updateFaces(in: source, framing: framing)
        updateProtectionBar(framing)
        undoButton?.isEnabled = framing.canUndo
        updateInspectionLabels(source: source, cut: cut, photo: photo)
    }

    private func updateInspectionLabels(source: EditorSource, cut: Int, photo: PhotoTransform) {
        let mode: String
        if source.isCalibration {
            mode = damaged ? "Source stripe at x = 1079" : "Original tiles"
        } else {
            mode = "Photo  ·  \(Int(source.size.width)) × \(Int(source.size.height)) px"
        }
        let cutLabel = "Seam \(seam + 1)  ·  x = \(cut)"
        let title = detail.isHidden ? "Slides \(seam + 1) & \(seam + 2)" : cutLabel
        let info = detail.isHidden ? "1080 × 1350 px each" : mode
        if status.text != title { status.text = title }
        if metadata.text != info { metadata.text = info }
        let description = detail.isHidden ? "\(title), \(cutLabel), \(mode)" : "\(cutLabel), \(mode)"
        if status.accessibilityLabel != description { status.accessibilityLabel = description }
        if source.isCalibration && photo.scale == 1 {
            detail.accessibilityLabel = damaged && seam == 0
                ? "A white stripe, one pixel wide, appears just left of the cut."
                : "The central green curve crosses this cut without a stripe."
        } else {
            detail.accessibilityLabel = "Magnified crop centered on seam \(seam + 1)"
        }
    }
}
#endif
