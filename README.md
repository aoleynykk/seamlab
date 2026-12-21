# SeamLab

A small iOS experiment for checking carousel seams. Reframe a panorama across three slides, inspect two neighboring tiles and introduce a controlled one-pixel stripe.

## Interactive demos

Open [the demo gallery](Docs/Demos/index.html) in a browser from a local checkout. On macOS, run `open Docs/Demos/index.html` from the project root. Keep the directory structure intact so the preview can load the calibration panorama. These HTML examples run offline, outside the app bundle.

- [Smart Seams](Docs/Demos/SeamLab-Discovery.html#lab) shows why shifting a photo by +52 px can break the adjacent cut. Try −72 px and compare both edges.
- [Hit testing](Docs/Demos/SeamLab-HitTesting.html) lets you tap a panorama and change zoom. Compare 138 pt and 139 pt at 1×.
- [Pinch and Fill](Docs/Demos/SeamLab-Pinch.html) simulates a moving pinch center. Compare **Move and zoom** with **Fill limit** to see when the photo stops tracking one axis.
- [PNG verification](Docs/Demos/SeamLab-Export.html) compares a synthetic one-column export fault with the same stripe deliberately included in the source.

## Run the calibration app

Use a Mac with Xcode 15 or newer and an iPhone simulator running iOS 16 or newer. Keep the project inside this directory. Its local Swift package reference resolves to the parent of Demo.

```sh
swift test
open Demo/SeamLabDemo.xcodeproj
```

Select the SeamLabDemo scheme and an iPhone simulator. Press Command-R to run. If Xcode asks for signing when a physical device is selected, select your development team and your own bundle ID.

### Reframe the photo

1. Pinch outward on the panorama. In Simulator, hold Option and drag outward. The fixture starts at exactly 1× Fill, so zoom in to make room to pan.
2. Drag the photo with one finger. The triangular markers stay on the document cuts. The detail view follows the same crop. Tap the other cut to check it without changing the framing.
3. Pinch inward or drag toward a corner. Fill stops each edge at the canvas boundary. **Undo crop** restores the previous framing in one step, including a continuous drag and pinch. **Reset** returns to the original framing and removes the test stripe.

### Protect a detail across both cuts

1. Touch and hold the panorama under a triangle. At 1× the photo has no spare width. The editor reports **No safe shift** and leaves the image in place.
2. Tap **Clear**, pinch outward, then hold under the triangle again. Each press marks a 180 × 180 document-pixel square at the current scale. The mark stays attached to the source as you reframe. Hold inside a mark to remove it.
3. Tap **Preview** to compare the suggested placement at either cut. **Ignore** keeps the original split until you change the framing or marks. **Apply** commits the shift and **Undo** restores the previous crop. **Clear** removes all marks.

The editor checks every mark against both cuts, with 12 px of clearance. It offers only whole-pixel horizontal moves that preserve Fill and keep each marked region fully visible. If a manual crop hides a mark, reframe or clear the marks first. Try the [two-region example](Docs/Demos/SeamLab-Discovery.html#lab) offline.

### Check the synthetic stripe

1. Tap **Reset** to start at 1×. Tap below the second triangle on the panorama to inspect **Seam 2**. Tap between the triangles and check that the selection stays on Seam 2. Return to **Seam 1**, scroll the bottom action strip to the end and tap **Add 1 px stripe**.
2. The last column of slide 1 turns white. Close the tools with **×** and reopen them. The chosen tiles must remain in place.
3. Return the action strip to the beginning. Tap **Seam 2**. The stripe is still in slide 1, outside this view. Tap **Reset** and return to **Seam 1**.

The demo reads the bundled synthetic PNG files. The detail panel covers 96 × 48 document pixels centered on the chosen cut. At 1× this is also 96 × 48 source pixels. The stripe belongs to source column 1079 and moves with the photo. Importing photos is outside this experiment.

### Export the current crop

1. Finish the gesture. If a suggested shift is in preview, choose **Apply** or **Ignore**.
2. Tap **Export** beside the slide size. The app writes `slide-01.png`, `slide-02.png` and `slide-03.png` in left-to-right order. Each image is 1080 × 1350 px. The source stripe, if enabled, is part of the image. Guides, marks and the magnifier stay in the editor.
3. After verification, choose **Share** and **Save to Files** to keep the PNGs. **Discard** releases the temporary files. **Cancel** or a change to the crop stops an export in progress.

`CarouselPNGExport` renders the original upright source with fractional placement into three separate sRGB bitmaps. Each tile uses the same transform and the integer offset of its half-open column range. Verification independently draws the entire 3240 × 1350 crop, decodes the saved files into RGBA8 and checks all 4,374,000 pixels, including columns 1079, 1080, 2159 and 2160. A mismatch blocks sharing and reports the pixel count and affected global columns. This fixed-size calibration check uses an extra full-canvas buffer of about 16.7 MiB.

## Test paths

| Where | Scope |
| --- | --- |
| Terminal, swift test | Pure Swift tests. On macOS this also runs the Core Graphics PNG checks. UIKit code is conditional. |
| Package.swift opened in Xcode, SeamLab-Package scheme on iPhone Simulator | Core tests, aspect-fit hit testing, gesture transitions and cancellation, preview geometry and toolbar layout at three widths in both layout directions. |
| Demo/SeamLabDemo.xcodeproj, SeamLabDemo scheme, Command-U | XCUITests cover pinch, drag, manual marks, preview, ignore, apply, undo, reset, seam selection, closing the panel after scrolling and verifying a reframed PNG export. |

A successful geometry test does not prove that a touch will survive gesture arbitration. Keep the UI test and also exercise the controls while the strip is decelerating on hardware. Record results in EVIDENCE.md.

## Code map

- `Sources/SeamCore/PhotoTransform.swift` maps oriented source pixels to document pixels and enforces Fill. `PhotoFraming` in SeamUI treats overlapping gestures as a single edit. The pinch center controls translation while both recognizers are active. Cancellation restores the framing from before the first gesture.
- `PhotoPreview` samples the same image and transform in two fixed document windows using Core Animation. Gesture updates change the sampled rectangles without cropping a new bitmap.
- `SeamProtection` projects source marks into the document and calls `SeamScene` in `Sources/SeamCore/Carousel.swift`. The solver checks the ends of each allowed interval against every protected box. This is quadratic in the number of box/seam pairs, appropriate for a small set of manual marks. The editor requests suggestions after a gesture ends.
- Samples/Calibration.swift assembles ordered, upright, opaque PNG fixtures into an sRGB bitmap for calibration. It deliberately allocates a full reference surface. A production exporter will draw one tile at a time.
- Sources/SeamUI/EditorToolbar.swift keeps the scrolling strip and close button in separate layout regions. InspectorDemoViewController.swift loads the two fixture sets off the main actor and selects a seam for inspection.
- Samples/Fixtures/README.md describes the reference data and their limits. The synthetic fault is a test condition.

## Selecting a seam

`OverviewLayout` fits the panorama into the image view and ignores taps in the padding. Coordinates start at the top left, with x increasing to the right and y down. `ViewportTransform` scales document x from pixels to local points, then adds the fitted image's left offset. A 3240 px panorama displayed at 324 pt starting at x = 18 pt places the cuts at 126 and 234 pt.

`nearestSeam` returns the closest cut in document pixels within 12 pt of the tap. The left cut wins a tie. The overview markers and hit testing share this transform. Use the **Seam 1** and **Seam 2** buttons or the adjustable panorama in VoiceOver to select a seam without aiming at a marker.
