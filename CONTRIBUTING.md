# Contributing

Thanks for helping. Issues and pull requests are both welcome.

## Set up

```sh
swift test                                  # zoom engine, springs, layout
open Demo/FluidTimelineDemo.xcodeproj       # try it
```

## Guidelines

- **Keep `Core/` free of UIKit.** If behaviour can be expressed as numbers, put it there and test it.
- **Every motion is interruptible.** Prefer springs that keep their velocity to `UIView.animate`,
  which is fine for fading bars and little else.
- **No private API and no dependencies.**
- **Do not add real people's photos** to the repository, including in screenshots. Use `SampleLibrary`.
- When you change how something moves, include a screen recording, and say how you arrived at any
  new constant.
