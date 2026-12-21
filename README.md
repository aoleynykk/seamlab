# SeamLab

A small iOS experiment for checking carousel seams. Inspect two neighboring tiles, introduce a controlled one-pixel stripe, close a scrolling panel, and compare a protected region with both cut positions.

## Interactive demos

Open [the demo gallery](Docs/Demos/index.html) in a browser from a local checkout. On macOS, run `open Docs/Demos/index.html` from the project root. Keep the directory structure intact so the preview can load the calibration panorama. These HTML examples run offline, outside the app bundle.

- [Smart Seams](Docs/Demos/SeamLab-Discovery.html#lab) shows why shifting a photo by +52 px can break the adjacent cut. Try −72 px and compare both edges.
- [Hit testing](Docs/Demos/SeamLab-HitTesting.html) lets you tap a panorama and change zoom. Compare 138 pt and 139 pt at 1×.

## Run the calibration app

Use a Mac with Xcode 15 or newer and an iPhone simulator running iOS 16 or newer. Keep the project inside this directory. Its local Swift package reference resolves to the parent of Demo.

```sh
swift test
open Demo/SeamLabDemo.xcodeproj
```

Select the SeamLabDemo scheme and an iPhone simulator. Press Command-R to run. If Xcode asks for signing when a physical device is selected, select your development team and your own bundle ID.

1. Tap below the second triangle on the panorama to inspect **Seam 2**. Tap between the triangles and check that the selection stays on Seam 2. Return to **Seam 1**, scroll the bottom action strip to the end and tap **Add 1 px stripe**.
2. The last column of slide 1 turns white. Close the tools with **×** and reopen them. The chosen tiles must remain in place.
3. Return the action strip to the beginning. Tap **Seam 2**. The stripe is still in slide 1, outside this view. Tap **Reset** and return to **Seam 1**.

The demo reads the bundled synthetic PNG files. Each detail panel shows 96 × 48 source pixels, centered on the boundary. The status describes the chosen fixture. The PNG comparison in XCTest establishes the actual pixel differences. The current demo does not import photos or render new exports.

## Test paths

| Where | Scope |
| --- | --- |
| Terminal, swift test | Pure Swift tests. On macOS this also runs the Core Graphics PNG checks. UIKit code is conditional. |
| Package.swift opened in Xcode, SeamLab-Package scheme on iPhone Simulator | Core tests, aspect-fit hit testing and toolbar layout at three widths in both layout directions. |
| Demo/SeamLabDemo.xcodeproj, SeamLabDemo scheme, Command-U | Two English-language XCUITests cover panorama selection, toolbar selection, the last action after scrolling, closing and reopening. |

A successful geometry test does not prove that a touch will survive gesture arbitration. Keep the UI test and also exercise the controls while the strip is decelerating on hardware. Record results in EVIDENCE.md.

## Code map

- Sources/SeamCore/Carousel.swift defines half-open pixel columns, conflicts, and a deterministic horizontal shift. All coordinates are in the document. Candidate shifts come from the ends of each allowed interval. A nonzero solution closest to zero must touch a bound. Checking every candidate against every protected box is quadratic in the number of box/seam pairs, appropriate for a small set of boxes. Detection and app integration are separate work.
- Samples/Calibration.swift assembles ordered, upright, opaque PNG fixtures into an sRGB bitmap for calibration. It deliberately allocates a full reference surface. A production exporter will draw one tile at a time.
- Sources/SeamUI/EditorToolbar.swift keeps the scrolling strip and close button in separate layout regions. InspectorDemoViewController.swift loads the two fixture sets off the main actor and selects a seam for inspection.
- Samples/Fixtures/README.md describes the reference data and their limits. The synthetic fault is a test condition.

## Selecting a seam

`OverviewLayout` fits the panorama into the image view and ignores taps in the padding. Coordinates start at the top left, with x increasing to the right and y down. `ViewportTransform` scales document x from pixels to local points, then adds the fitted image's left offset. A 3240 px panorama displayed at 324 pt starting at x = 18 pt places the cuts at 126 and 234 pt.

`nearestSeam` returns the closest cut in document pixels within 12 pt of the tap. The left cut wins a tie. The overview markers and hit testing share this transform. Use the **Seam 1** and **Seam 2** buttons or the adjustable panorama in VoiceOver to select a seam without aiming at a marker.
