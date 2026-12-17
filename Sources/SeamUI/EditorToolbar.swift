#if canImport(UIKit)
import UIKit

/// The scroll view and the close button own disjoint rectangles, even during a bounce.
@MainActor
public final class EditorToolbar: UIView {
    let strip = UIScrollView()
    let closeButton = UIButton(type: .system)
    private let actions = UIStackView()
    public var onClose: (() -> Void)?

    public override init(frame: CGRect) {
        super.init(frame: frame)
        accessibilityIdentifier = "editor.toolbar"
        backgroundColor = .secondarySystemBackground
        layer.cornerRadius = 18
        layer.cornerCurve = .continuous
        strip.accessibilityIdentifier = "editor.tools"
        strip.clipsToBounds = true
        strip.showsHorizontalScrollIndicator = true
        strip.alwaysBounceVertical = false
        strip.contentInsetAdjustmentBehavior = .never
        actions.axis = .horizontal
        actions.spacing = 8
        actions.alignment = .fill
        closeButton.accessibilityIdentifier = "editor.close"
        closeButton.accessibilityLabel = "Close tools"
        closeButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        closeButton.backgroundColor = .tertiarySystemBackground
        closeButton.layer.cornerRadius = 22
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        addSubview(strip)
        addSubview(closeButton)
        strip.addSubview(actions)
        for view in [strip, actions, closeButton] as [UIView] {
            view.translatesAutoresizingMaskIntoConstraints = false
        }
        let safe = safeAreaLayoutGuide
        let content = strip.contentLayoutGuide
        NSLayoutConstraint.activate([
            strip.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 8),
            strip.trailingAnchor.constraint(equalTo: closeButton.leadingAnchor, constant: -8),
            strip.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            strip.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8),
            strip.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            closeButton.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -8),
            closeButton.centerYAnchor.constraint(equalTo: strip.centerYAnchor),
            closeButton.widthAnchor.constraint(equalToConstant: 44),
            closeButton.heightAnchor.constraint(equalToConstant: 44),
            actions.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            actions.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            actions.topAnchor.constraint(equalTo: content.topAnchor),
            actions.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            actions.heightAnchor.constraint(equalTo: strip.frameLayoutGuide.heightAnchor)
        ])
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) { fatalError("Use init(frame:)") }

    @objc private func closeTapped() { onClose?() }

    @discardableResult
    public func addTool(_ title: String, id: String, perform: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.accessibilityIdentifier = id
        button.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 88).isActive = true
        button.addAction(UIAction { _ in perform() }, for: .touchUpInside)
        actions.addArrangedSubview(button)
        return button
    }
}
#endif
