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
        layer.cornerRadius = 22
        layer.cornerCurve = .continuous
        strip.accessibilityIdentifier = "editor.tools"
        strip.clipsToBounds = true
        strip.showsHorizontalScrollIndicator = true
        strip.alwaysBounceVertical = false
        strip.contentInsetAdjustmentBehavior = .never
        actions.axis = .horizontal
        actions.spacing = 4
        actions.alignment = .fill
        closeButton.accessibilityIdentifier = "editor.close"
        closeButton.accessibilityLabel = "Close tools"
        closeButton.setImage(UIImage(systemName: "xmark",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)), for: .normal)
        closeButton.tintColor = .label
        closeButton.backgroundColor = .tertiarySystemBackground
        closeButton.layer.cornerRadius = 22
        closeButton.addAction(UIAction { [weak self] _ in self?.onClose?() }, for: .touchUpInside)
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

    @discardableResult
    public func addTool(_ title: String, id: String, symbol: String? = nil,
                        perform: @escaping () -> Void) -> UIButton {
        var style = UIButton.Configuration.plain()
        style.buttonSize = .small
        style.preferredSymbolConfigurationForImage = .init(pointSize: 19, weight: .medium)
        style.title = title
        style.titleLineBreakMode = .byTruncatingTail
        style.image = symbol.flatMap { UIImage(systemName: $0) }
        style.imagePlacement = .top
        style.imagePadding = 5
        style.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 6, bottom: 4, trailing: 6)
        style.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var result = attributes
            result.font = .preferredFont(forTextStyle: .caption1)
            return result
        }
        let button = UIButton(configuration: style)
        button.accessibilityIdentifier = id
        button.configurationUpdateHandler = { button in
            var style = button.configuration
            style?.baseForegroundColor = button.isSelected ? button.tintColor : .label
            style?.background.backgroundColor = button.isSelected ? button.tintColor.withAlphaComponent(0.12) : .clear
            style?.background.cornerRadius = 14
            button.configuration = style
        }
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.setContentCompressionResistancePriority(UILayoutPriority(999), for: .horizontal)
        actions.addArrangedSubview(button)
        // Keep the four editing actions together when their labels fit. At larger
        // text sizes, let the strip grow instead of truncating any of them.
        let slot = button.widthAnchor.constraint(equalTo: strip.frameLayoutGuide.widthAnchor,
            multiplier: 0.25, constant: -3 * actions.spacing / 4)
        slot.priority = UILayoutPriority(500)
        let minimum = button.widthAnchor.constraint(greaterThanOrEqualToConstant: 64)
        minimum.priority = .defaultHigh
        NSLayoutConstraint.activate([slot, minimum])
        button.addAction(UIAction { _ in perform() }, for: .touchUpInside)
        return button
    }
}
#endif
