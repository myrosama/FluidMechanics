import FluidTimeline
import UIKit

/// Puts a `TimelineView` and a `ViewerController` together into a photo library screen.
final class LibraryViewController: UIViewController {
    private enum Source: String { case sample, photos }

    private let timeline = TimelineView()
    private let headerBlur = EdgeBlurView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let menuButton = UIButton(type: .system)
    private var viewer: ViewerController?
    private var subtitleKey: String?

    private var source: Source {
        get { UserDefaults.standard.string(forKey: "source").flatMap(Source.init) ?? .sample }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "source") }
    }

    private let rangeFormatter: DateIntervalFormatter = {
        let formatter = DateIntervalFormatter()
        formatter.dateTemplate = "MMM d y"
        return formatter
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        timeline.delegate = self
        view.addSubview(timeline)
        view.addSubview(headerBlur)

        titleLabel.text = "Library"
        titleLabel.font = .systemFont(ofSize: 34, weight: .bold)
        titleLabel.accessibilityTraits = .header
        subtitleLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        view.addSubview(titleLabel)
        view.addSubview(subtitleLabel)

        configureMenuButton()
        view.addSubview(menuButton)
        Task { await load(source) }
    }

    private func configureMenuButton() {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) { menuButton.configuration = .glass() } else { menuButton.configuration = .gray() }
        #else
        menuButton.configuration = .gray()
        #endif
        menuButton.configuration?.cornerStyle = .capsule
        menuButton.configuration?.baseForegroundColor = .label
        menuButton.configuration?.image = UIImage(systemName: "line.3.horizontal.decrease")
        menuButton.configuration?.preferredSymbolConfigurationForImage = .init(pointSize: 17, weight: .medium)
        menuButton.configuration?.contentInsets = .zero
        menuButton.preferredBehavioralStyle = .pad
        menuButton.accessibilityLabel = "View Options"
        menuButton.showsMenuAsPrimaryAction = true
        menuButton.menu = UIMenu(children: [UIDeferredMenuElement.uncached { [weak self] done in
            done(self?.menuElements() ?? [])
        }])
    }

    private func menuElements() -> [UIMenuElement] {
        let zoomIn = UIAction(title: "Zoom In", image: UIImage(systemName: "plus.magnifyingglass"),
                              attributes: timeline.canZoomIn ? .keepsMenuPresented : .disabled) { [weak self] _ in self?.timeline.zoomIn() }
        let zoomOut = UIAction(title: "Zoom Out", image: UIImage(systemName: "minus.magnifyingglass"),
                               attributes: timeline.canZoomOut ? .keepsMenuPresented : .disabled) { [weak self] _ in self?.timeline.zoomOut() }
        let sample = UIAction(title: "Sample Photos", state: source == .sample ? .on : .off) { [weak self] _ in
            Task { await self?.load(.sample) }
        }
        let photos = UIAction(title: "My Photos", state: source == .photos ? .on : .off) { [weak self] _ in
            Task { await self?.load(.photos) }
        }
        return [UIMenu(options: .displayInline, children: [zoomIn, zoomOut]),
                UIMenu(title: "Show", options: .displayInline, children: [sample, photos])]
    }

    private func load(_ requested: Source) async {
        switch requested {
        case .sample:
            source = .sample
            timeline.library = SampleLibrary()
        case .photos:
            if let library = await PhotoKitLibrary.authorized() {
                source = .photos
                timeline.library = library
            } else {
                source = .sample
                if timeline.library == nil { timeline.library = SampleLibrary() }
                showAccessAlert()
            }
        }
        subtitleKey = nil
    }

    private func showAccessAlert() {
        let alert = UIAlertController(title: "No Access to Photos",
                                      message: "Allow access in Settings to browse your own library. Your photos never leave this device.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Not Now", style: .cancel))
        alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { _ in
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        })
        present(alert, animated: true)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let safe = view.safeAreaInsets, top = max(safe.top, 12)
        timeline.frame = view.bounds
        timeline.contentInsets = UIEdgeInsets(top: top + 62, left: 0, bottom: safe.bottom + 12, right: 0)
        headerBlur.frame = CGRect(x: 0, y: 0, width: view.bounds.width, height: top + 84)
        titleLabel.frame = CGRect(x: 20, y: top + 2, width: view.bounds.width - 100, height: 42)
        subtitleLabel.frame = CGRect(x: 20, y: top + 43, width: view.bounds.width - 100, height: 20)
        menuButton.frame = CGRect(x: view.bounds.width - 20 - 44, y: top + 4, width: 44, height: 44)
        viewer?.view.frame = view.bounds
    }

    // MARK: Keyboard

    override var canBecomeFirstResponder: Bool { true }

    override var keyCommands: [UIKeyCommand]? {
        let zoomIn = UIKeyCommand(title: "Zoom In", action: #selector(zoomInCommand), input: "=", modifierFlags: .command)
        let zoomOut = UIKeyCommand(title: "Zoom Out", action: #selector(zoomOutCommand), input: "-", modifierFlags: .command)
        let close = UIKeyCommand(title: "Back", action: #selector(closeViewerCommand), input: UIKeyCommand.inputEscape)
        return viewer == nil ? [zoomIn, zoomOut] : [close]
    }

    @objc private func zoomInCommand() { timeline.zoomIn() }
    @objc private func zoomOutCommand() { timeline.zoomOut() }
    @objc private func closeViewerCommand() { viewer?.close() }

    override var childForStatusBarHidden: UIViewController? { viewer }
    override var childForHomeIndicatorAutoHidden: UIViewController? { viewer }

    // MARK: Header

    private func updateSubtitle() {
        // Follows the zoom: the overview labels months instead.
        subtitleLabel.alpha = min(max((timeline.engine.zoomScale - 1.5) / 0.6, 0), 1)
        guard subtitleLabel.alpha > 0 else { return }
        guard let library = timeline.library, let visible = timeline.visibleItems else {
            subtitleLabel.text = nil
            return
        }
        let key = timeline.isAtEnd ? "count-\(library.count)" : "\(visible)"
        guard key != subtitleKey else { return }
        subtitleKey = key
        if timeline.isAtEnd {
            subtitleLabel.text = library.count == 1 ? "1 Item" : "\(library.count.formatted()) Items"
        } else if let start = library.item(at: visible.lowerBound).creationDate,
                  let end = library.item(at: visible.upperBound).creationDate {
            subtitleLabel.text = rangeFormatter.string(from: start, to: max(start, end))
        }
    }
}

extension LibraryViewController: TimelineViewDelegate {
    func timelineViewDidUpdate(_ view: TimelineView) { updateSubtitle() }

    func timelineViewDidReload(_ view: TimelineView) {
        subtitleKey = nil
        updateSubtitle()
        viewer?.libraryDidChange()
    }

    func timelineView(_ view: TimelineView, didSelectItemAt index: Int) {
        guard let library = view.library else { return }
        // A viewer still flying home is replaced; its photo is already back in the grid.
        if let viewer { viewerDidClose(viewer) }
        let viewer = ViewerController(library: library, index: index)
        viewer.delegate = self
        addChild(viewer)
        viewer.view.frame = self.view.bounds
        self.view.addSubview(viewer.view)
        viewer.didMove(toParent: self)
        self.viewer = viewer
        viewer.open()
        setNeedsStatusBarAppearanceUpdate()
    }
}

extension LibraryViewController: ViewerControllerDelegate {
    func viewer(_ viewer: ViewerController, frameForItemAt index: Int) -> CGRect? {
        guard let frame = timeline.frameForItem(at: index) else { return nil }
        let converted = timeline.convert(frame, to: viewer.view)
        return converted.intersects(viewer.view.bounds) ? converted : nil
    }

    func viewer(_ viewer: ViewerController, thumbnailForItemAt index: Int) -> CGImage? {
        timeline.thumbnail(forItemAt: index)
    }

    func viewer(_ viewer: ViewerController, didShowItemAt index: Int?) {
        timeline.setHiddenItem(index)
        if let index { timeline.revealItem(at: index) }
    }

    func viewerDidClose(_ viewer: ViewerController) {
        guard viewer === self.viewer else { return }
        timeline.setHiddenItem(nil)
        viewer.willMove(toParent: nil)
        viewer.view.removeFromSuperview()
        viewer.removeFromParent()
        self.viewer = nil
        setNeedsStatusBarAppearanceUpdate()
        becomeFirstResponder()
    }
}
