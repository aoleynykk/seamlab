# SeamLab

A small iOS experiment for checking carousel seams. Inspect two neighboring tiles, introduce a controlled one-pixel stripe, close a scrolling panel, and compare a protected region with both cut positions.

## Run the calibration app

Use a Mac with Xcode 15 or newer and an iPhone simulator running iOS 16 or newer. Keep the project inside this directory. Its local Swift package reference resolves to the parent of Demo.

```sh
swift test
open Demo/SeamLabDemo.xcodeproj
```

Select the SeamLabDemo scheme and an iPhone simulator. Press Command-R to run. If Xcode asks for signing when a physical device is selected, select your development team and your own bundle ID.

1. Observe the center of Seam 1. Scroll the bottom action strip to the end and tap **Add 1 px stripe**.
2. The last column of slide 1 turns white. Close the tools with **×** and reopen them. The chosen tiles must remain in place.
3. Return the action strip to the beginning. Tap **Seam 2**. The stripe is still in slide 1, outside this view. Tap **Reset** and return to **Seam 1**.

The demo reads the bundled synthetic PNG files. Each detail panel shows 96 × 48 source pixels, centered on the boundary. The status describes the chosen fixture. The PNG comparison in XCTest establishes the actual pixel differences. The current demo does not import photos or render new exports.

## Test paths

| Where | Scope |
| --- | --- |
| Terminal, swift test | Pure Swift tests. On macOS this also runs the Core Graphics PNG checks. UIKit code is conditional. |
| Package.swift opened in Xcode, SeamUI scheme on iPhone Simulator | Layout and hit tests at three widths, in both layout directions. Select the SeamUITests suite in the Test navigator. |
| Demo/SeamLabDemo.xcodeproj, SeamLabDemo scheme, Command-U | One English-language XCUITest of the final toolbar action, closing and reopening. |

A successful geometry test does not prove that a touch will survive gesture arbitration. Keep the UI test and also exercise the controls while the strip is decelerating on hardware. Record results in EVIDENCE.md.

## Code map

- Sources/SeamCore/Carousel.swift defines half-open pixel columns, conflicts, and a deterministic horizontal shift. All coordinates are in the document. Candidate shifts come from the ends of each allowed interval. A nonzero solution closest to zero must touch a bound. Checking every candidate against every protected box is quadratic in the number of box/seam pairs, appropriate for a small set of boxes. Detection and app integration are separate work.
- Samples/Calibration.swift assembles ordered, upright, opaque PNG fixtures into an sRGB bitmap for calibration. It deliberately allocates a full reference surface. A production exporter will draw one tile at a time.
- Sources/SeamUI/EditorToolbar.swift keeps the scrolling strip and close button in separate layout regions. InspectorDemoViewController.swift loads the two fixture sets off the main actor and selects a seam for inspection.
- Samples/Fixtures/README.md describes the reference data and their limits. The synthetic fault is a test condition.

## Next small change

Add a reversible transform from document pixels to screen points. With 3240 document pixels fitted into 324 points starting at x = 18 pt, the cuts must land at 126 and 234 pt. A tap within 12 pt should select the closest cut. Preserve the buttons as an accessible alternative.
# seamlab
