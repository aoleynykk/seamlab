#if canImport(UIKit)
import UIKit
import SeamCore
import SeamSamples

/// A calibration screen. No Photos access and no writes to the library.
@MainActor
public final class InspectorDemoViewController: UIViewController {
    private let overview = SeamOverviewView(frame: .zero)
    private let detail = PhotoPreview(frame: .zero)
    private let status = UILabel()
    private let protectionBar = UIStackView()
    private let advice = UILabel()
    private let primary = UIButton(configuration: .tinted())
    private let secondary = UIButton(configuration: .plain())
    private let tools = EditorToolbar(frame: .zero)
    private let openButton = UIButton(type: .system)
    private let exportButton = UIButton(configuration: .tinted())
    private var exporting: Task<Void, Never>?
    private var seam = 0
    private var damaged = false
    private var framing: PhotoFraming?
    private weak var undoButton: UIButton?
    private var samples: [CGImage] = []
    private var loading: Task<Void, Never>?

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        view.tintColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.82, green: 0.95, blue: 0.47, alpha: 1)
                : UIColor(red: 0.10, green: 0.38, blue: 0.29, alpha: 1)
        }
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

        let heading = label("Seam Inspector", .largeTitle)
        heading.accessibilityTraits.insert(.header)
        let caption = label("3 slides  ·  1080 × 1350 px each", .subheadline)
        caption.textColor = .secondaryLabel
        exportButton.configuration?.title = "Export"
        exportButton.accessibilityIdentifier = "export.png"
        exportButton.isEnabled = false
        exportButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        exportButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        exportButton.addAction(UIAction { [weak self] _ in self?.toggleExport() }, for: .touchUpInside)
        let summary = UIStackView(arrangedSubviews: [caption, exportButton])
        summary.alignment = .center
        summary.spacing = 8
        status.numberOfLines = 0
        status.font = .preferredFont(forTextStyle: .headline)
        status.adjustsFontForContentSizeCategory = true
        status.text = "Loading calibration images…"
        status.accessibilityIdentifier = "inspector.status"
        detail.isAccessibilityElement = true
        detail.accessibilityIdentifier = "inspector.detail"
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
        let hint = label("Pinch the panorama to zoom, then drag. Touch and hold a detail to protect it or remove its mark. Tap a triangle to inspect a cut.", .body)
        hint.textColor = .secondaryLabel
        for item in [heading, summary, overview, protectionBar, status, detail, hint] as [UIView] {
            stack.addArrangedSubview(item)
        }
        stack.setCustomSpacing(4, after: heading)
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
            detail.heightAnchor.constraint(equalTo: detail.widthAnchor, multiplier: 0.5),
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
        updateDockHeight()
        tools.onClose = { [weak self] in self?.showTools(false) }
        tools.addTool("Seam 1", id: "seam.first") { [weak self] in self?.select(0) }
        tools.addTool("Seam 2", id: "seam.second") { [weak self] in self?.select(1) }
        tools.addTool("Reset", id: "seam.reset") { [weak self] in
            self?.framing?.reset()
            self?.setFault(false)
        }
        undoButton = tools.addTool("Undo crop", id: "photo.undo") { [weak self] in
            self?.exporting?.cancel()
            self?.framing?.undo()
            self?.render()
        }
        undoButton?.isEnabled = false
        tools.addTool("Add 1 px stripe", id: "seam.fault") { [weak self] in self?.setFault(true) }
        openButton.setTitle("Open tools", for: .normal)
        openButton.accessibilityIdentifier = "editor.open"
        openButton.isHidden = true
        openButton.addAction(UIAction { [weak self] _ in self?.showTools(true) }, for: .touchUpInside)

        loading = Task { [weak self] in
            do {
                let result = try await Task.detached(priority: .userInitiated) {
                    try [Calibration.load("panorama"), Calibration.join(Calibration.damaged)]
                }.value
                guard let self, !Task.isCancelled else { return }
                let source = CGSize(width: result[0].width, height: result[0].height)
                guard let fill = PhotoTransform(filling: source) else { throw Fixtures.Failure.unexpectedDimensions }
                self.framing = PhotoFraming(fill: fill)
                self.samples = result
                self.render()
            } catch {
                self?.status.text = "Could not read the sample PNGs. Check the package resources."
            }
        }
    }

    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        exporting?.cancel()
    }

    private func toggleExport() {
        if let exporting {
            exporting.cancel()
            return
        }
        guard let photo = framing?.exportPhoto else { return }
        let source = samples[damaged ? 1 : 0]
        exportButton.configuration?.title = "Cancel"
        exporting = Task { [weak self] in
            defer {
                self?.exporting = nil
                self?.exportButton.configuration?.title = "Export"
                self?.exportButton.isEnabled = self?.framing?.exportPhoto != nil
            }
            do {
                let snapshot = try CarouselPNGExport(source: source, photo: photo)
                let files = try await snapshot.writeVerified()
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
        let font = UIFont.preferredFont(forTextStyle: .headline, compatibleWith: traitCollection)
        let height = max(68, ceil(font.lineHeight) + 32)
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
        protectionBar.isHidden = framing.marks.isEmpty
        guard !framing.marks.isEmpty else { return }
        let action: String?
        let alternative: String
        switch framing.protection {
        case let .shift(dx):
            let direction = dx < 0 ? "left" : "right"
            advice.text = "\(framing.preview == nil ? "Shift" : "Preview") \(abs(dx)) px \(direction)"
            action = framing.preview == nil ? "Preview" : "Apply"
            alternative = "Ignore"
        case .clear:
            advice.text = "Both cuts clear"
            action = framing.canUndo ? "Undo" : nil
            alternative = "Clear"
        case .blocked:
            advice.text = "No safe shift. Try zooming in."
            action = nil
            alternative = "Clear"
        case .cropped:
            advice.text = "A mark is cropped. Reframe first."
            action = nil
            alternative = "Clear"
        case nil:
            advice.text = framing.ignored ? "Split kept" : "Reframing…"
            action = nil
            alternative = "Clear"
        }
        primary.isHidden = action == nil
        primary.configuration?.title = action
        secondary.configuration?.title = alternative
    }

    private func render() {
        guard samples.count == 2, let framing else { return }
        let image = samples[damaged ? 1 : 0]
        let cut = Carousel.seams[seam]
        let area = CGRect(x: cut - 48, y: 716, width: 96, height: 48)
        let photo = framing.preview ?? framing.photo
        if framing.exportPhoto == nil { exporting?.cancel() }
        exportButton.isEnabled = exporting != nil || framing.exportPhoto != nil
        overview.display(image, photo: photo, selectedIndex: seam, marks: framing.marks)
        detail.display(image, photo: photo, documentRect: area)
        updateProtectionBar(framing)
        undoButton?.isEnabled = framing.canUndo
        let mode = damaged ? "Source stripe at x = 1079" : "Original tiles"
        let text = "Seam \(seam + 1)  ·  x = \(cut)\n\(mode)"
        if status.text != text { status.text = text }
        if photo.scale == 1 {
            detail.accessibilityLabel = damaged && seam == 0
                ? "A white stripe, one pixel wide, appears just left of the cut."
                : "The central green curve crosses this cut without a stripe."
        } else {
            detail.accessibilityLabel = "Magnified crop centered on seam \(seam + 1)"
        }
    }
}
#endif
