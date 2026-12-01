# FluidTimeline

A photo timeline for iOS that zooms continuously between column counts, with a viewer that
opens out of its thumbnail and can be thrown back into it. Written in Swift and UIKit, with no
dependencies and no private API.

| Pinch to zoom | Viewer |
| :---: | :---: |
| <img src="docs/media/pinch.gif" width="280" alt="Pinching the grid from 3 to 15 columns and back"> | <img src="docs/media/viewer.gif" width="280" alt="Opening a photo, paging, and closing it into its thumbnail"> |

The photos above are painted by the built-in sample library.

## What it does

**Timeline**
- One continuous zoom through 15, 5, 3 and 1 columns. Stop anywhere, reverse, or cross several levels in one pinch.
- The photo under your fingers stays under your fingers, and its row never changes while other rows cross-fade.
- Every motion can be interrupted: grab the grid while it settles, or scroll before it has finished.
- Month labels in the overview, where a tap zooms in on the tapped photo.

**Viewer**
- The square crop opens into the full photo as it grows, and closes back into whichever photo you paged to.
- Drag down or pinch in to dismiss. The throw keeps its velocity, and the grid below can already be scrolled.
- Pinch and double-tap zoom, a filmstrip scrubber, and an info panel that pushes the photo up.

**Everywhere**
- 120 Hz on ProMotion displays, Liquid Glass on iOS 26 and blur before that.
- VoiceOver, Reduce Motion, keyboard (⌘+ and ⌘−) and trackpad pinch.

## Try it

Open `Demo/FluidTimelineDemo.xcodeproj` and run. It starts with a generated library, so no
photo access is needed. Choose **My Photos** from the menu in the corner to use your own; photos
never leave the device.

In the Simulator, hold Option to pinch. On a Mac, choose the *My Mac (Mac Catalyst)* destination
and pinch on the trackpad.

Requires Xcode 26 and iOS 17 or later.

## Use it

Add the package:

```swift
.package(url: "https://github.com/myrosama/FluidMechanics", branch: "main")
```

Show a library:

```swift
import FluidTimeline

let timeline = TimelineView()
timeline.contentInsets = UIEdgeInsets(top: 100, left: 0, bottom: 34, right: 0)
timeline.library = SampleLibrary()          // or: await PhotoKitLibrary.authorized()
timeline.delegate = self
```

Open a photo:

```swift
func timelineView(_ view: TimelineView, didSelectItemAt index: Int) {
    let viewer = ViewerController(library: view.library!, index: index)
    viewer.delegate = self                  // supplies thumbnail frames
    addChild(viewer)
    viewer.view.frame = self.view.bounds
    self.view.addSubview(viewer.view)
    viewer.didMove(toParent: self)
    viewer.open()
}
```

[`LibraryViewController`](Demo/FluidTimelineDemo/LibraryViewController.swift) is a complete example.
To show photos from somewhere else, implement [`MediaLibrary`](Sources/FluidTimeline/Media/MediaLibrary.swift).
To change the zoom stops, set `levelsProvider`:

```swift
timeline.levelsProvider = { _ in [
    GridLevel(columns: 11, spacing: 0.5, isOverview: true),
    GridLevel(columns: 4, spacing: 2),
    GridLevel(columns: 2, spacing: 2),
] }
```

For 120 Hz on iPhone, add `CADisableMinimumFrameDurationOnPhone` = `YES` to your Info.plist.

## How it works

[docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md) explains the technique and the measurements behind it.
In short:

1. **Two grids, one pitch.** Neighbouring levels are drawn at the same tile size, aligned on one
   photo. The denser grid stays opaque and the sparser one fades in on top.
2. **A path, not a reflow.** The anchor photo is given a column at every level, and its position is
   linear in tile size between them. No layout is ever interpolated.
3. **Springs in log space.** Zoom is multiplicative, so the spring acts on `log(tile size)`.
4. **Residuals, not targets.** On release the scroll view immediately holds the final offset, and
   the engine adds a decaying offset on top. That is why scrolling during a settle works.

```
Sources/FluidTimeline
├── Core/       Zoom engine, springs, layout. No UIKit; runs under `swift test`.
├── Timeline/   TimelineView and the per-level tile renderer.
├── Viewer/     Hero transition, pages, filmstrip, info panel.
├── Media/      MediaLibrary, PhotoKit, generated samples, thumbnail cache.
└── Support/    Display link and glass helpers.
```

## Performance

Main-thread time per frame, Release build, Mac Catalyst on an M1, 2,400 items:

| | median | p99 | worst |
| --- | ---: | ---: | ---: |
| Pinching across levels | 0.15 ms | 2.3 ms | 4.2 ms |
| Scrolling the overview (456 tiles), images loading | 1.5 ms | 4.2 ms | 4.9 ms |
| Scrolling 3 columns | 0.5 ms | 2.0 ms | 2.3 ms |

The budget at 120 Hz is 8.3 ms. Numbers from real iPhones are welcome.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Good places to start: video playback inside the viewer,
multi-selection by dragging, rotation while dismissing, and sectioned layouts.

## License

[MIT](LICENSE). This project is not affiliated with or endorsed by Apple. It contains no Apple
code or assets.
