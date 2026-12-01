#if canImport(UIKit)
import UIKit

/// Floating controls: Liquid Glass where the system has it, a blur elsewhere.
@MainActor
enum Glass {
    static var effect: UIVisualEffect {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            let effect = UIGlassEffect()
            effect.isInteractive = true
            return effect
        }
        #endif
        return UIBlurEffect(style: .systemUltraThinMaterial)
    }

    /// A capsule to put controls in.
    static func capsule() -> UIVisualEffectView {
        let view = CapsuleEffectView(effect: effect)
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            view.cornerConfiguration = .capsule()
            return view
        }
        #endif
        view.clipsToBounds = true
        return view
    }

    /// A standalone round (or, with a title, pill-shaped) button.
    static func button(symbol: String? = nil, title: String? = nil, label: String) -> UIButton {
        var configuration: UIButton.Configuration
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            configuration = .glass()
        } else {
            configuration = blurred()
        }
        #else
        configuration = blurred()
        #endif
        configuration.cornerStyle = .capsule
        configuration.baseForegroundColor = .label
        if let symbol {
            configuration.image = UIImage(systemName: symbol)
            configuration.preferredSymbolConfigurationForImage = .init(pointSize: 17, weight: .medium)
            configuration.contentInsets = .zero
        }
        configuration.title = title
        let button = UIButton(configuration: configuration)
        button.preferredBehavioralStyle = .pad
        button.accessibilityLabel = label
        return button
    }

    /// A button without a background, for use inside a capsule.
    static func plainButton(symbol: String, label: String) -> UIButton {
        var configuration = UIButton.Configuration.plain()
        configuration.image = UIImage(systemName: symbol)
        configuration.preferredSymbolConfigurationForImage = .init(pointSize: 18, weight: .medium)
        configuration.baseForegroundColor = .label
        configuration.contentInsets = .zero
        let button = UIButton(configuration: configuration)
        button.preferredBehavioralStyle = .pad
        button.accessibilityLabel = label
        return button
    }

    private static func blurred() -> UIButton.Configuration {
        var configuration = UIButton.Configuration.plain()
        configuration.background.visualEffect = UIBlurEffect(style: .systemUltraThinMaterial)
        return configuration
    }

    private final class CapsuleEffectView: UIVisualEffectView {
        override func layoutSubviews() {
            super.layoutSubviews()
            if clipsToBounds { layer.cornerRadius = bounds.height / 2 }
        }
    }
}
#endif
